# F01 · Authentication & Role-Based Onboarding — SwiftUI developer handover

> **Revision provenance.** This is the verified revision prepared by M04 and **applied here** as Batch 02 of the M06 design synchronization. The pre-sync revision is preserved in git history — superseded, never deleted — and the staging copy remains at `docs/design/_fresh/m04-f01/proposed/docs/handover/F01-AUTHENTICATION.md` as evidence of what was reviewed. F01 only.
> **Developer:** M1 Saleh Abdulla (`202300540`) · **Primary tester:** M3 Tasbeeh (`202305409`) — doc 02 §7; the developer is never the tester.
> **Status:** 🟡 **Handover Prepared — Visual Verification Pending.** Specification complete, runtime and visual evidence absent. **Nothing here is a `Verified Pass`.**
> **Standard** [doc 19](../19-FEATURE-MVVM-HANDOVER.md) §14–§15 · **Screen truth** [doc 03](../03-SCREEN-INVENTORY.md) §A/§B/§M · **Feature map** [doc 17](../17-FIGMA-FEATURE-MAP.md)
> **Registers:** decision status in [doc 20](../20-DECISION-REGISTER.md) · feature seams in [doc 21](../21-CROSS-FEATURE-CONTRACTS.md) · proposed task ids in [doc 23](../23-TASK-ID-REGISTER.md) · project rules in [doc 24](../24-PROJECT-RULES.md) *(Revision 1.0 · 68 rules · preliminarily approved)*.
> **Links** are written for this file's own location (`docs/handover/`), which is why they read `../design/…`; they resolve from here. They deliberately do **not** resolve from the staging copy.
> **Design package:** verified M01–M03 — **37 F01 frames** = 15 canonical + 2 adjacent + 20 state frames; **59 publication files** staged.
> **Figma** `uzTHnydXGeZSmImS5k2cLv` · dark page `83:2` · light page `1:4` *(archived — see D5)*.
> **Provenance.** This revision supersedes the version measured at commit `c362ce5`. Its node ids, hashes, specification paths and reaction counts come from the verified M01–M03 package; its Swift inventory and test list were re-read from the repository. The earlier revision is preserved in git history and is not deleted — only superseded.

## 0. Reading rules

**Authority order when documents disagree:** doc 02 (ownership) → doc 03 (what a screen must do) → doc 19 (structure) → this file (implementation detail) → `docs/design/f01/` (appearance only). A design export never overrides an approved requirement.

| Term | Means | Does NOT mean |
|---|---|---|
| **Observed** | Read from the verified Figma package or the Swift source | Approved, required, or working at runtime |
| **Approved requirement** | Stated by doc 02/03 or a recorded decision (Q10–Q13, D1–D5) | Visible in a frame |
| **Approved deviation** | The app deliberately differs from the frame, reason recorded | A defect |
| **Pending owner decision** | Only M1 may answer; nothing is built first | A task an agent may resolve |
| **Figma Update Required** | The frame must be redrawn; no code follows it | A code change |
| **Missing** | Absent after reading the file | Absent because a grep found nothing |

Every node id, hash and path below is generated from `m03-sync-manifest.json`, so it can be checked against the artifact rather than trusted.

## 1. Feature card

|  |  |
|---|---|
| Feature | **F01** Authentication & Role-Based Onboarding |
| Implementation owner | **M1 Saleh Abdulla** (`202300540`) — doc 02 §2, subject to the documented team ownership confirmation |
| Primary tester | **M3 Tasbeeh** (`202305409`) — doc 02 §7 |
| Design author (frames) | **M1 Saleh** — every F01 frame carries `Saleh_202300540` |
| Historical contributors | Every F01 commit to date is M1's (`docs/13` §M1). None is reattributed here. |
| Allocated screens | **15** — A01–A10, B01–B04, M14 (doc 02 §3) |
| Verified frames | **37** = 15 canonical + 2 adjacent F01 frames (B06/B07) + 20 state frames; B05 belongs to F07 |
| Design references | 30 already published in `docs/design/f01/` (15 dark + 15 archived light) + 22 new dark PNGs staged → 52 references after the sync |
| Code folders | `Features/Auth` (12) · `Features/Onboarding` (4) · `Features/ProfileSetup` (12) · `Features/Notifications/SettingsView.swift` (M14 host) · `Features/Home/SignedInHomeView.swift` |
| Shared services | `Core/Auth` (7 files) · `Core/Profile` · `Core/State` · `Core/Localisation` |
| Tests | 20 test files (§7.3) |
| Task register | 12 tasks (7 actionable, 5 blocked) · 42 parts · 8 legacy ids (T1–T8) · 5 decisions |
| Status |  **Handover Prepared — Visual Verification Pending** · 12 of 15 screens implemented · M14 confirmation missing (sign-out works) · A09/A10 absent by decision · no runtime evidence |


## 2. Purpose and scope

**Purpose.** Take a verified human from launch to the signed-in home and through the profile wizard, without ever letting a client choose its own privileges.

| In F01 scope | Outside F01 (owned elsewhere) |
|---|---|
| Launch and session restore · onboarding pager · sign-up · email verification · log-in · password-reset request · 3-step profile wizard · sign-out confirmation (M14) | Dashboard/home (F07 `B05`) · AI surfaces consuming B02/B03 (F03, F06) · Settings itself (F14) · purchases (F13) · notifications (F14) |
| Reading the role from custom claims | Writing a role, or any role picker — prohibited (Q13, doc 19 §16) |
| Rendering the wizard answers back to the student | Deciding what F03/F06 do with those answers |

**Three rules that override convenience:**

1. **No role step.** `firestore.rules` accepts only `role == "student"` on create and pins it with `keeps("role")`; roles arrive as custom claims out of band (`docs/09` Q13). A10 is a documented prototype deviation, not a screen to build.
2. **No OTP, no in-app reset, no Face ID, no Apple sign-in.** Each is a recorded decision with a reason (T5 · `docs/09` R22 · P1 deferral · Guideline 4.8).
3. **Design is reference, not authority.** Where a frame contradicts an approved rule the rule wins and the frame becomes *Figma Update Required* (§13).

## 3. Ownership, authorship and testing

| Concern | Person | Evidence |
|---|---|---|
| Implementation owner | **M1 Saleh Abdulla** | doc 02 §2/§2.3; doc 13 §M1 |
| Primary tester | **M3 Tasbeeh** | doc 02 §7 — a developer never tests his own feature |
| Frame author (all F01 frames) | **M1 Saleh** (`Saleh_202300540`) | frame-name suffix read per file in M03 |
| Historical commits | **M1 only** | `docs/13` §M1 — no F01 commit by another member exists |
| F14 seam (M14 host screen) | **M1**, tester M3 | doc 02 §2.3; coordinate, ownership does not move |
| B02/B03/B04 consumers | F03 (M2) · F06 (M3) · F07 (M3) | doc 02 §7 — screen development is M1's, feature ownership is theirs |

**Three distinctions this file refuses to merge:** *frame author*, *screen developer*, *feature owner*. For F01 all three are M1 — which is exactly why the B02/B03/B04 seam is easy to get wrong: those screens are M1's to build and F03/F06/F07's to define.

## 4. Approved requirements and decision references

**Verbatim feature requirement (doc 02 §4, row F01):** *"Get a verified user onto the correct role-specific home screen."* Flow: launch → splash → onboarding (3) → sign up → verify email → profile wizard → role home, **with no role step**.

| ID | Approved requirement | Settled in | Status |
|---|---|---|---|
| R1 | Every account is created as a free **student**; tutor/admin roles arrive as custom claims out of band | `docs/09` Q13; `firestore.rules` | Implemented |
| R2 | Email verification uses an emailed **link**, not an OTP code | A06 approved deviation | Implemented |
| R3 | Password reset completes on the provider's **hosted page** | A09; `docs/09` R22 | Implemented |
| R4 | Name is **required** on sign-up; the third password rule is **a symbol** | `PasswordStrength`; T6 redraw pending | Implemented |
| R5 | B03 stores `weeklyStudyGoalHours` (1–40, default 12) and `targetGrade` (A–D placeholder); **no exam-date pickers** | `docs/09` Q11, Q12 | Implemented |
| R6 | B01 accepts free-text institution/subjects; a typed subject's name is its id; a known name selects the existing course | `docs/09` Q10 | Implemented |
| R7 | B02 stores exactly one learning style F03's prompt builder understands | F03 contract (M2) | Implemented — contract unconfirmed |
| R8 | A05 offers **no Apple sign-in** (Guideline 4.8; no paid developer account) | doc 03 A05 | Implemented (absent) |
| R9 | A07 **Face ID** is a P1 deferral and must not ship as a dead control | doc 03 A07 | Deferred |
| R10 | M14 asks before ending a session and offers the offline-copies choice | doc 03 §M; D4 | **Missing (T-F01-01)** |
| R11 | Every string exists in both catalogues — `tools/check-strings.py` | doc 19 §6 | Enforced by CI |
| R12 | Design tokens only — no literal colour, size, padding or radius | doc 19 §7; `check-tokens.sh` | Enforced by CI |

**Rejected, never to be reintroduced:** D29 Exam Boost · D30 Study-to-Unlock (doc 02; doc 17 §8). **Open owner decisions:** D1–D5 (§15). Nothing in this file resolves one.

## 5. Business rules and validation

| Rule | Enforced where | Surfaced as |
|---|---|---|
| Session is the single routing source of truth; no screen decides "logged in" itself | `AppContainer` + `RootView` | the screen never renders |
| Role and plan are never written by the client | `firestore.rules` + `AuthService` | a rejected write, not a hidden button |
| Verification state is re-read from the server, never a cached token | `EmailVerificationViewModel.checkNow()` | `AppError` |
| Sign-up: name required · email format · password length + number + **symbol** | `SignUpViewModel` + `PasswordStrength` | field-level errors |
| Reset confirmation is identical for known and unknown addresses | `ForgotPasswordViewModel` | one confirmation, always |
| Credential errors are a **banner**, never a field error | `LoginViewModel` | `SFErrorBanner` |
| Profile completeness is derived from stored fields, not a client flag | `StoredProfile.isComplete` | wizard shown at the resume step |
| A typed subject/institution is stored as typed; a known name maps to the catalogue entry | B01 view model | nothing — it must not fail |
| Wizard answers are echoed on B04 from `ProfileSetupAnswers`, never re-derived | `ProfileSetupCompleteViewModel` | — |
| Sign-out clears the session **and** `profileStatus` | `AuthService.signOut` + `AppContainer` | — |
| Every user-facing failure is an `AppError` with localised title/message/recovery | `Core/State/AppError` | `SFErrorBanner` / `SFErrorView` |


## 6. Architecture — structure now → target

Standard: doc 19 — `App → Features → Core → DesignSystem`, dependencies downward only, DI through `AppContainer`, no singletons. **No F01 file has been moved**: relocation is a separately approved migration that edits `StudyForge.xcodeproj` and needs macOS (doc 19 §13).

| Layer | Now (flat) | Target |
|---|---|---|
| Views | `Features/Auth/*View.swift` (6) · `Features/Onboarding/OnboardingView.swift` · `Features/ProfileSetup/ProfileSetup*View.swift` (5) | `…/Views/` |
| ViewModels | `Login/SignUp/ForgotPassword/EmailVerification/Onboarding/ProfileSetup{Academic,LearningStyle,StudyGoals,Complete}ViewModel` | `…/ViewModels/` |
| Services | `Core/Auth/{AuthService,FirebaseAuthService,MockAuthService,AuthStateStream}.swift` · `Features/Onboarding/OnboardingStore.swift` | `Core/Auth/*` stays shared; `OnboardingStore` → `Features/Onboarding/Services/` |
| Models | `Core/Auth/{UserSession,CustomClaims,PasswordStrength}.swift` · `OnboardingPage` · `ProfileSetup{Answers,Step,FlowModel}` | `Core/Auth/*` stays; rest → `…/Models/` |
| `Features/Auth/Services/` | — | **must not be created** — every service is shared |

**Dependency direction, readable as a test:** a view may use `DesignSystem` types and the `Core` protocols it is given; a `Core` type must never import a `Feature`; a `DesignSystem` component must not know a screen name. Breaking this is a structural rejection, not a style note.

## 7. Code inventory, dependencies, resources and tests

| Views | Responsibility |
|---|---|
| `Features/Auth/SplashView.swift` | A01 — tile, wordmark, tagline, indicator; no dots |
| `Features/Auth/AuthFlowView.swift` | Navigation container A01–A10 → wizard |
| `Features/Auth/LoginView.swift` | A07 — email/password, forgot link, error banner |
| `Features/Auth/SignUpView.swift` | A05 — name/email/password, strength meter, legal sentence |
| `Features/Auth/ForgotPasswordView.swift` | A08 — request + sent confirmation |
| `Features/Auth/EmailVerificationView.swift` | A06 — link-sent status, re-check, countdown, switch account |
| `Features/Auth/DemoAccounts.swift` | Demo-account shortcuts used by the switcher |
| `Features/Auth/DeveloperAccountSwitcher.swift` | Injected fakes/roles for demos — **DEBUG tooling, not a student screen** |
| `Features/Onboarding/OnboardingView.swift` | A02–A04 — pager, `SFPageDots`, Skip, diagram, three claims |
| `Features/ProfileSetup/ProfileSetupFlowView.swift` | Wizard container and step navigation |
| `Features/ProfileSetup/ProfileSetupAcademicView.swift` | B01 |
| `Features/ProfileSetup/ProfileSetupLearningStyleView.swift` | B02 |
| `Features/ProfileSetup/ProfileSetupStudyGoalsView.swift` | B03 |
| `Features/ProfileSetup/ProfileSetupCompleteView.swift` | B04 |
| `Features/Notifications/SettingsView.swift` | M14 host — sign-out lives here (**F14 folder**) |
| `Features/Home/SignedInHomeView.swift` | Post-auth landing; B04's current destination |

| ViewModels · services · models | Owns |
|---|---|
| `LoginViewModel` | email + password, validation, `isSubmitting`, `error: AppError?` |
| `SignUpViewModel` | name/email/password, `PasswordStrength` evaluation, submit, error |
| `ForgotPasswordViewModel` | email, send, `didSend` confirmation, error |
| `EmailVerificationViewModel` | resend countdown, `checkNow()` re-query, `signOut()` |
| `OnboardingViewModel` | `index`, `pageCount`, `isOnLastPage`, `primaryTitle`, `advance()`, `skip()`, `select(_:)`, `isFinished` |
| `ProfileSetupAcademicViewModel` | institution, major, year, subjects, free-text entry |
| `ProfileSetupLearningStyleViewModel` | one `LearningStyle` choice |
| `ProfileSetupStudyGoalsViewModel` | weekly hours (1–40), target grade |
| `ProfileSetupCompleteViewModel` | summary built from `ProfileSetupAnswers` |
| `Core/Auth/AuthService.swift` (protocol) | sign up/in/out, session, verification state, reset email |
| `Core/Auth/FirebaseAuthService.swift` | production implementation |
| `Core/Auth/MockAuthService.swift` | deterministic tests, previews, offline dev |
| `Core/Auth/AuthStateStream.swift` | the session state the splash waits on |
| `Features/Onboarding/OnboardingStore.swift` (protocol) | whether the pager is complete |
| `Core/Profile/ProfileService` | profile read/write and the "profile complete" gate |
| `Core/Auth/UserSession.swift` · `Core/Auth/CustomClaims.swift` | session model · **read-only** role claims |
| `Core/Auth/PasswordStrength.swift` | length/class rules and the strength band (stays in Core) |
| `Features/Onboarding/OnboardingPage.swift` | three pages: titles, bodies, `symbolName` |
| `Features/ProfileSetup/ProfileSetupAnswers.swift` | the wizard's collected answers |
| `Features/ProfileSetup/ProfileSetupStep.swift` | step enum and order |
| `Features/ProfileSetup/ProfileSetupFlowModel.swift` | step state machine |

| Dependencies · resources · tests | Detail |
|---|---|
| `DesignSystem` tokens | `ColorTokens`, `TypeScale`, `Spacing`, `Radius`, `Layout` — no literal colour, size, padding or radius; `tools/check-tokens.sh` keeps `docs/06` §1.1 and `ColorTokens.swift` in agreement (25 tokens) |
| `DesignSystem` components (17) | `SFPageDots`, `SFPipelineDiagram`, `SFPrimaryButton`, `SFTextField`, `SFPasswordField`, `SFPasswordStrengthMeter`, `SFErrorBanner`, `SFErrorView`, `SFLoadingView`, `SFMonogram`, `SFChoiceChip`, `SFRadioCard`, `SFSegmentedField`, `SFSlider`, `SFChipFlow`, `SFDetailRow`, `SFEmptyStateView` |
| `Core` · `App` | `Core/State/AppError.swift`, `Core/State/LoadState.swift`, `Core/Localisation/L10n.swift`, `App/AppContainer.swift`, `App/RootView.swift` |
| `Resources` | `Resources/en.lproj/Localizable.strings` and `Resources/ar.lproj/Localizable.strings` — 960 keys per language, parity enforced by `tools/check-strings.py`; `Resources/Assets.xcassets` (app icon, accent colour, brand mark); `StudyForge.storekit` belongs to F13. |
| Localisation key groups | `auth.*` (titles, fields, errors, `auth.signUp.termsUnavailable`) · `onboarding.*` (as `privacy.title/body/onDevice/cloud/training`, plus `pageIndicator` and `stepIndicator`) · `profileSetup.*` · `error.*` (24 localised `AppError` keys) |
| Tests (20 files, `ios/StudyForge/StudyForgeTests/`) | `AuthServiceTests.swift`, `AuthViewModelTests.swift`, `AuthInputTests.swift`, `AuthErrorMappingTests.swift`, `AppErrorLocalizationTests.swift`, `L10nTests.swift`, `EmailVerificationTests.swift`, `PasswordEvaluatorTests.swift`, `CustomClaimsTests.swift`, `DeveloperAccountSwitcherTests.swift`, `OnboardingTests.swift`, `OnboardingStoreTests.swift`, `ProfileSetupAcademicTests.swift`, `ProfileSetupLearningStyleTests.swift`, `ProfileSetupStudyGoalsTests.swift`, `ProfileSetupCompleteTests.swift`, `ProfileSetupAnswersTests.swift`, `ProfileSetupStepTests.swift`, `ProfileSetupFlowModelTests.swift`, `ProfileGateTests.swift`, `StoredProfileTests.swift`, `ProfileViewModelTests.swift`, `ProfileEditTests.swift` |

**No new shared component is required by any F01 screen** (measured, M1 report §7.5). **No test covers `SplashView`, `OnboardingView` rendering, `SFPageDots` visuals or M14**, and no runtime pass exists for any F01 screen — a green suite evidences view models and services only.

## 8. Verified design reference manifest

Generated from `m03-sync-manifest.json`. `sha256` is the verified export hash (12 hex chars shown); the spec column is the proposed `sf.designspec/4` path. **Reactions are observed prototype links, not approved requirements** — a wired frame proves someone can click through it, nothing more.

### 8.1 Canonical screens (15)

| F01 screen | Figma frame | Node | Dark PNG (permanent path) | sha256 | Spec file | Nodes | Texts | React. | M03 |
|---|---|---|---|---|---|---|---|---|---|
| A01 | `DARK_01_Splash_Logo_Saleh_202300540` | `84:13` | `docs/design/f01/A01-splash-dark-84-13.png` | 14b60a437cc3 | `DARK-01-Splash-Logo-Saleh-202300540__84-13.json` | 22 | 4 | 2 | IDENTICAL |
| A02 | `DARK_02_Onboarding_ValueProp_Saleh_202300540` | `84:24` | `docs/design/f01/A02-onboarding-value-prop-dark-84-24.png` | 6c543c229400 | `DARK-02-Onboarding-ValueProp-Saleh-202300540__84-24.json` | 31 | 5 | 5 | IDENTICAL |
| A03 | `DARK_03_Onboarding_HowItWorks_Saleh_202300540` | `84:42` | `docs/design/f01/A03-onboarding-how-it-works-dark-84-42.png` | 86655530cb6d | `DARK-03-Onboarding-HowItWorks-Saleh-202300540__84-42.json` | 54 | 16 | 7 | IDENTICAL |
| A04 | `DARK_04_Onboarding_AIPrivacy_Saleh_202300540` | `84:69` | `docs/design/f01/A04-onboarding-ai-privacy-dark-84-69.png` | 342a21c5c309 | `DARK-04-Onboarding-AIPrivacy-Saleh-202300540__84-69.json` | 31 | 4 | 5 | IDENTICAL |
| A05 | `DARK_05_SignUp_Email_Saleh_202300540` | `85:2` | `docs/design/f01/A05-signup-email-dark-85-2.png` | 78f55d01e051 | `DARK-05-SignUp-Email-Saleh-202300540__85-2.json` | 44 | 15 | 11 | IDENTICAL |
| A06 | `DARK_06_SignUp_OTP_Verify_Saleh_202300540` | `85:27` | `docs/design/f01/A06-verify-email-dark-85-27.png` | bbc6cfbc3edb | `DARK-06-SignUp-OTP-Verify-Saleh-202300540__85-27.json` | 36 | 12 | 7 | IDENTICAL |
| A07 | `DARK_07_Login_Saleh_202300540` | `85:44` | `docs/design/f01/A07-login-dark-85-44.png` | ca5566818534 | `DARK-07-Login-Saleh-202300540__85-44.json` | 31 | 10 | 8 | IDENTICAL |
| A08 | `DARK_08_ForgotPassword_Request_Saleh_202300540` | `85:67` | `docs/design/f01/A08-forgot-password-request-dark-85-67.png` | cf97f97a1706 | `DARK-08-ForgotPassword-Request-Saleh-202300540__85-67.json` | 26 | 7 | 6 | IDENTICAL |
| A09 | `DARK_09_ForgotPassword_Confirm_Saleh_202300540` | `85:85` | `docs/design/f01/A09-forgot-password-confirm-dark-85-85.png` | 0c4734207589 | `DARK-09-ForgotPassword-Confirm-Saleh-202300540__85-85.json` | 28 | 6 | 6 | IDENTICAL |
| A10 | `DARK_10_RoleSelect_Saleh_202300540` | `85:99` | `docs/design/f01/A10-role-select-dark-85-99.png` | d2d7a478a8a6 | `DARK-10-RoleSelect-Saleh-202300540__85-99.json` | 64 | 16 | 8 | IDENTICAL |
| B01 | `DARK_11_ProfileSetup_Academic_Saleh_202300540` | `85:123` | `docs/design/f01/B01-profile-setup-academic-dark-85-123.png` | 35703c23bfd3 | `DARK-11-ProfileSetup-Academic-Saleh-202300540__85-123.json` | 81 | 26 | 40 | IDENTICAL |
| B02 | `DARK_12_ProfileSetup_LearningStyle_Saleh_202300540` | `85:157` | `docs/design/f01/B02-profile-setup-learning-style-dark-85-157.png` | d195dd63e15a | `DARK-12-ProfileSetup-LearningStyle-Saleh-202300540__85-157.json` | 124 | 20 | 104 | IDENTICAL |
| B03 | `DARK_13_ProfileSetup_StudyGoals_Saleh_202300540` | `85:185` | `docs/design/f01/B03-profile-setup-study-goals-dark-85-185.png` | 7ede9b71e14e | `DARK-13-ProfileSetup-StudyGoals-Saleh-202300540__85-185.json` | 77 | 20 | 45 | IDENTICAL |
| B04 | `DARK_14_ProfileSetup_Complete_Saleh_202300540` | `85:214` | `docs/design/f01/B04-profile-setup-complete-dark-85-214.png` | a591215e3ee7 | `DARK-14-ProfileSetup-Complete-Saleh-202300540__85-214.json` | 56 | 18 | 37 | IDENTICAL |
| M14 | `DARK_141_Logout_Confirm_Saleh_202300540` | `85:2527` | `docs/design/f01/M14-logout-confirm-dark-85-2527.png` | dc0a13c00415 | `DARK-141-Logout-Confirm-Saleh-202300540__85-2527.json` | 16 | 5 | 5 | IDENTICAL |

### 8.2 Archived light references (15) — preserved, never re-published

| F01 screen | Light node | File | Status of this reference |
|---|---|---|---|
| A01 | `1:64` | `A01-splash-light-archived-1-64.png` | Archived page — reference only, pending D5 |
| A02 | `1:72` | `A02-onboarding-value-prop-light-1-72.png` | Approved |
| A03 | `1:87` | `A03-onboarding-how-it-works-light-1-87.png` | Approved — the vertical step list the app already renders |
| A04 | `1:111` | `A04-onboarding-ai-privacy-light-1-111.png` | Pending decision (D2) — its body is a third variant of the privacy claim |
| A05 | `1:125` | `A05-signup-email-light-1-125.png` | Approved except the legal links (D3); this frame has no name field |
| A06 | `1:147` | `A06-verify-email-light-1-147.png` | Approved and current — the link flow; only the dark frame is outdated |
| A07 | `1:161` | `A07-login-light-1-161.png` | Approved, with a Face ID control that is an approved deferral — do not build it as a dead control |
| A08 | `1:181` | `A08-forgot-password-request-light-1-181.png` | Approved |
| A09 | `1:196` | `A09-forgot-password-confirm-light-1-196.png` | Approved deferral reference — the frame is a sent-confirmation, matching the hosted-page reality |
| A10 | `1:207` | `A10-role-select-light-1-207.png` | Approved deviation reference (Q13) — it already reads "Continue as student" |
| B01 | `1:228` | `B01-profile-setup-academic-light-1-228.png` | Approved |
| B02 | `1:259` | `B02-profile-setup-learning-style-light-1-259.png` | Approved |
| B03 | `1:284` | `B03-profile-setup-study-goals-light-1-284.png` | Approved in part — it contains an Exam dates control the approved decision defers (Q11); do not build it |
| B04 | `1:310` | `B04-profile-setup-complete-light-1-310.png` | Approved |
| M14 | `1:882` | `M14-logout-confirm-light-archived-1-882.png` | Archived light reference exported; not a scope decision |

Light is **archived for submission purposes**, not deleted and not excluded: dark is the primary submitted prototype and every screen keeps a light position until D5 rules. Reading the page title *"archived, out of scope"* as a product decision is not acceptable.

### 8.3 Newly verified state frames (20) — published, supplementary by definition

These exist in the verified inventory and were absent from the repository until M03/M04. They carry **no canonical screen ID**: they are states of the screen in the *Base* column, and every one is now a permanent design reference so a state can be reviewed instead of imagined.

| Base | Group | Node | Code | Figma frame | Permanent PNG | Specification | React. |
|---|---|---|---|---|---|---|---|
| A10 | Role select states | `1499:250` | `10d` | `DARK_10d_RoleSelect_CodeCleared` | `docs/design/f01/10d-role-select-code-cleared-dark-1499-250.png` | `DARK-10d-RoleSelect-CodeCleared__1499-250.json` | 5 |
| A10 | Role select states | `1499:309` | `10b` | `DARK_10b_RoleSelect_Tutor` | `docs/design/f01/10b-role-select-tutor-dark-1499-309.png` | `DARK-10b-RoleSelect-Tutor__1499-309.json` | 8 |
| A10 | Role select states | `1499:368` | `10c` | `DARK_10c_RoleSelect_Admin` | `docs/design/f01/10c-role-select-admin-dark-1499-368.png` | `DARK-10c-RoleSelect-Admin__1499-368.json` | 8 |
| A10 | Role select states | `1505:46` | `10e` | `DARK_10e_Tutor_Setup_Saleh_202300540` | `docs/design/f01/10e-tutor-setup-dark-1505-46.png` | `DARK-10e-Tutor-Setup-Saleh-202300540__1505-46.json` | 9 |
| A10 | Role select states | `1505:88` | `10f` | `DARK_10f_Admin_Setup_Saleh_202300540` | `docs/design/f01/10f-admin-setup-dark-1505-88.png` | `DARK-10f-Admin-Setup-Saleh-202300540__1505-88.json` | 8 |
| B01 | Academic setup states | `1578:313` | `11c` | `DARK_11c_ProfileSetup_Academic_Year2_Saleh_202300540` | `docs/design/f01/11c-profile-setup-academic-year2-dark-1578-313.png` | `DARK-11c-ProfileSetup-Academic-Year2-Saleh-202300540__1578-313.json` | 10 |
| B01 | Academic setup states | `1578:372` | `11d` | `DARK_11d_ProfileSetup_Academic_Year3_Saleh_202300540` | `docs/design/f01/11d-profile-setup-academic-year3-dark-1578-372.png` | `DARK-11d-ProfileSetup-Academic-Year3-Saleh-202300540__1578-372.json` | 10 |
| B01 | Academic setup states | `1578:431` | `11e` | `DARK_11e_ProfileSetup_Academic_Year4_Saleh_202300540` | `docs/design/f01/11e-profile-setup-academic-year4-dark-1578-431.png` | `DARK-11e-ProfileSetup-Academic-Year4-Saleh-202300540__1578-431.json` | 10 |
| B01 | Academic setup states | `1663:397` | `11j` | `DARK_11j_AddCourse_Year1_Focused_Saleh_202300540` | `docs/design/f01/11j-add-course-year1-focused-dark-1663-397.png` | `DARK-11j-AddCourse-Year1-Focused-Saleh-202300540__1663-397.json` | 5 |
| B01 | Academic setup states | `1663:417` | `11k` | `DARK_11k_AddCourse_Year2_Focused_Saleh_202300540` | `docs/design/f01/11k-add-course-year2-focused-dark-1663-417.png` | `DARK-11k-AddCourse-Year2-Focused-Saleh-202300540__1663-417.json` | 5 |
| B01 | Academic setup states | `1663:437` | `11l` | `DARK_11l_AddCourse_Year3_Focused_Saleh_202300540` | `docs/design/f01/11l-add-course-year3-focused-dark-1663-437.png` | `DARK-11l-AddCourse-Year3-Focused-Saleh-202300540__1663-437.json` | 5 |
| B01 | Academic setup states | `1663:457` | `11m` | `DARK_11m_AddCourse_Year4_Focused_Saleh_202300540` | `docs/design/f01/11m-add-course-year4-focused-dark-1663-457.png` | `DARK-11m-AddCourse-Year4-Focused-Saleh-202300540__1663-457.json` | 5 |
| B01 | Academic setup states | `1673:207` | `11n` | `DARK_11n_AddCourse_Year1_Empty_Saleh_202300540` | `docs/design/f01/11n-add-course-year1-empty-dark-1673-207.png` | `DARK-11n-AddCourse-Year1-Empty-Saleh-202300540__1673-207.json` | 5 |
| B01 | Academic setup states | `1673:222` | `11o` | `DARK_11o_AddCourse_Year2_Empty_Saleh_202300540` | `docs/design/f01/11o-add-course-year2-empty-dark-1673-222.png` | `DARK-11o-AddCourse-Year2-Empty-Saleh-202300540__1673-222.json` | 5 |
| B01 | Academic setup states | `1673:237` | `11p` | `DARK_11p_AddCourse_Year3_Empty_Saleh_202300540` | `docs/design/f01/11p-add-course-year3-empty-dark-1673-237.png` | `DARK-11p-AddCourse-Year3-Empty-Saleh-202300540__1673-237.json` | 5 |
| B01 | Academic setup states | `1673:252` | `11q` | `DARK_11q_AddCourse_Year4_Empty_Saleh_202300540` | `docs/design/f01/11q-add-course-year4-empty-dark-1673-252.png` | `DARK-11q-AddCourse-Year4-Empty-Saleh-202300540__1673-252.json` | 5 |
| B03 | Study-goal states | `1732:128` | `13b` | `DARK_13b_StudyGoals_State8h_Saleh_202300540` | `docs/design/f01/13b-study-goals-state8h-dark-1732-128.png` | `DARK-13b-StudyGoals-State8h-Saleh-202300540__1732-128.json` | 45 |
| B03 | Study-goal states | `1732:216` | `13c` | `DARK_13c_StudyGoals_State20h_Saleh_202300540` | `docs/design/f01/13c-study-goals-state20h-dark-1732-216.png` | `DARK-13c-StudyGoals-State20h-Saleh-202300540__1732-216.json` | 45 |
| B04 | Completion variants | `1753:198` | `14b` | `DARK_14b_ProfileSetup_Complete_375x667_Saleh_202300540` | `docs/design/f01/14b-profile-setup-complete-375x667-dark-1753-198.png` | `DARK-14b-ProfileSetup-Complete-375x667-Saleh-202300540__1753-198.json` | 37 |
| B04 | Completion variants | `1753:254` | `14c` | `DARK_14c_ProfileSetup_Complete_RTL_Saleh_202300540` | `docs/design/f01/14c-profile-setup-complete-rtl-dark-1753-254.png` | `DARK-14c-ProfileSetup-Complete-RTL-Saleh-202300540__1753-254.json` | 37 |

Each state frame has a `sf.designspec/4` file beside the canonical ones in `docs/design/specifications/f01/`; the full path is in `DESIGN-MANIFEST.json` under feature `F01`.
**Duplicate renders, measured:** 2 hash groups contain more than one F01 frame — 11j (1663:397) = 11k (1663:417) = 11l (1663:437); 11n (1673:207) = 11o (1673:222) = 11p (1673:237). The same drawing was exported under more than one node id. It is a *design* observation carried from M01: every node keeps its own verified export, no file is deduplicated, and no requirement changes. Treat it as one state with several placements, not three screens.
`14b` is a **375 × 667** variant and `14c` is the **RTL** render — both useful as layout evidence, neither a new screen.

### 8.4 Adjacent frames — identified so nobody counts them twice

| Screen | Node | Title | Owner | Light frame | Permanent PNG (staged) | Note |
|---|---|---|---|---|---|---|
| B05 | `85:236` | Student home | F07 (M3) | `1:329` 15_Home_Dashboard_Student_Saleh_202300540 | `docs/design/f07/B05-home-dashboard-student-dark-85-236.png` | B04's intended destination. Published in `docs/design/f07/` by the M03 plan, not in the F01 set. F01 does not implement it. |
| B06 | `85:285` | Profile view | unresolved — doc 03 B06 vs docs/17 "not F01 canonical" | `1:375` 16_Profile_View_Saleh_202300540 | `docs/design/f01/B06-profile-view-dark-85-285.png` | Newly exported by M03 to `docs/design/f01/`. Flagged as conflict C03; not counted as an F01 canonical screen until ruled. |
| B07 | `85:339` | Profile edit | unresolved — doc 03 B07 vs docs/17 "not F01 canonical" | `1:426` 17_Profile_Edit_Saleh_202300540 | `docs/design/f01/B07-profile-edit-dark-85-339.png` | Newly exported by M03 to `docs/design/f01/`. Flagged as conflict C03; the light frame `1:426` notes avatar upload needs Blaze storage, so a monogram is shown. |

The light frames `1:329` / `1:375` / `1:426` are **not exported** and stay unexported by this revision; the page ids `0:59` (cover) and `1:9` (states board) are page-level, not screen references. A later light pass (`T-F01-B5` / D5) decides whether they are needed. `1:449` is F14's settings screen and its frame name was never read, so it is recorded by id only rather than guessed.
B06 and B07 are flagged under conflict **C03**: doc 03 carries them as F01 P1 screens (B06 `16_Profile_View`, B07 `17_Profile_Edit`) while doc 17 §6 lists `85:285` / `85:339` as *"present but NOT F01 canonical"*. They are published as references and are **not** counted among the 15 canonical screens until M1 rules.

## 9. Screen specifications — group A (authentication & onboarding)

All 15 blocks use the doc 19 §15 field set. **Layout is expressed as hierarchy, components and tokens — never as Figma coordinates**: the frames are 390 × 844 with Inter, while the app is SwiftUI with SF Pro, Dynamic Type to AX5 and Arabic mirroring. Read a frame for *relationship and emphasis*, never for an x/y to copy.

### 1. A01 · Splash — `84:13`

| Field | Value |
|---|---|
| F01 screen ID | **F01 A01** (feature-qualified — screen codes are feature-scoped, conflict C09) |
| Figma frame | `DARK_01_Splash_Logo_Saleh_202300540` |
| Figma link | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=84-13) |
| Frame size | 390 × 844 · export 2× (780 × 1688) |
| Dark reference | [A01-splash-dark-84-13.png](../design/f01/A01-splash-dark-84-13.png) · sha256 `14b60a437cc3` · already published, byte-identical · IDENTICAL |
| Light reference | [A01-splash-light-archived-1-64.png](../design/f01/A01-splash-light-archived-1-64.png) · node `1:64` · Archived page — reference only, pending D5 |
| Specification | `docs/design/specifications/f01/DARK-01-Splash-Logo-Saleh-202300540__84-13.json` · sha256 `17439142bd12` |
| Verified scale | 22 nodes · 4 text nodes · 2 prototype reactions (observed) |
| Implementation | Implemented |
| Developer / tester | M1 Saleh / M3 Tasbeeh |
| Tasks | `T-F01-02` · `T7` · `D1` · `T-F01-07` |
| M03 status | IDENTICAL · canonical · approval `PENDING_REVIEW` |

- **Purpose.** Hold the launch while the session is restored, then resolve to exactly one destination.
- **Layout and hierarchy.** Centred column on `surface`: brand tile 112 pt (radius 28), wordmark, tagline, indeterminate indicator + caption.<br>One composited lockup — not three independent accessible elements.
- **Components (all existing — reuse, do not rebuild).** `SFLoadingView` (progress indicator)<br>Asset-catalogue brand mark
- **Colour and typography tokens.** `surface`, `surfaceVariant` tile<br>`outline` border at 40 %<br>`textPrimary` wordmark, `textSecondary` tagline<br>`displayL` + `body`
- **Navigation.** No controls. `RootView` branches on the resolved session.
- **Prototype interactions.** Observed: the frame carries prototype reactions, but none was exercised in this milestone.
- **Business rules.** Resolve only when `AuthStateStream` emits a value — never on a timer.<br>Exactly one destination: onboarding, sign-in or signed-in home.
- **States.** Loading (only). No empty, error or success state exists here — a failed session read is the root's concern.
- **RTL (Arabic).** Identical in Arabic — no directional content.
- **Accessibility.** Indicator carries a label<br>Lockup reads as one element<br>No focusable control
- **Existing implementation.** `Features/Auth/SplashView.swift` — tile, wordmark, tagline, indicator.
- **Remaining implementation.** None in code. The frame's three dots are an open owner decision (D1) and are **not** in the app; the archived light frame's 72 pt shadowed gradient tile must not be copied (`docs/06` §1.1).
- **Current Swift paths.** `ios/StudyForge/StudyForge/Features/Auth/SplashView.swift`
- **Target paths.** `Features/Auth/Views/SplashView.swift` (relocation not approved)
- **Dependencies.** `Core/Auth/AuthStateStream`<br>`App/AppContainer`<br>`App/RootView`
- **Pass scenario.** Launches, shows tile + tagline + indicator, resolves to exactly one destination.
- **Fail scenario.** Never resolves, flashes the wrong screen, or shows page dots that page nothing.
- **Acceptance criteria.** Cold start on device, both appearances and both languages, no wrong-screen flash; the D1 ruling recorded.

### 2. A02 · Onboarding — value proposition — `84:24`

| Field | Value |
|---|---|
| F01 screen ID | **F01 A02** (feature-qualified — screen codes are feature-scoped, conflict C09) |
| Figma frame | `DARK_02_Onboarding_ValueProp_Saleh_202300540` |
| Figma link | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=84-24) |
| Frame size | 390 × 844 · export 2× (780 × 1688) |
| Dark reference | [A02-onboarding-value-prop-dark-84-24.png](../design/f01/A02-onboarding-value-prop-dark-84-24.png) · sha256 `6c543c229400` · already published, byte-identical · IDENTICAL |
| Light reference | [A02-onboarding-value-prop-light-1-72.png](../design/f01/A02-onboarding-value-prop-light-1-72.png) · node `1:72` · Approved |
| Specification | `docs/design/specifications/f01/DARK-02-Onboarding-ValueProp-Saleh-202300540__84-24.json` · sha256 `2b62c8feb231` |
| Verified scale | 31 nodes · 5 text nodes · 5 prototype reactions (observed) |
| Implementation | Implemented |
| Developer / tester | M1 Saleh / M3 Tasbeeh |
| Tasks | `T-F01-03` · `T1` |
| M03 status | IDENTICAL · canonical · approval `PENDING_REVIEW` |

- **Purpose.** First of three onboarding pages: state the product promise and offer Skip.
- **Layout and hierarchy.** Header with Skip trailing; hero illustration; headline; body.<br>Footer = `SFPageDots` + primary button inside `Layout.screenMargin`, capped content width.
- **Components (all existing — reuse, do not rebuild).** `SFPageDots`<br>`SFPrimaryButton`<br>`OnboardingView` pager (`TabView`, `indexDisplayMode: .never`)
- **Colour and typography tokens.** `surface`<br>`sfTitle` headline / `sfBody` body<br>`primary` button<br>dots `primary` / `outline`
- **Navigation.** Skip → onboarding complete<br>Primary → page 2<br>Swipe → page change only
- **Prototype interactions.** Observed: Skip and primary carry prototype reactions; swipe is component behaviour, not a Figma reaction.
- **Business rules.** Skip completes onboarding immediately.<br>Swiping changes the page and **never** completes onboarding.<br>Only the last page's primary button finishes.
- **States.** Static page. No loading, empty or error state.
- **RTL (Arabic).** Header mirrors; the illustration is decorative and hidden.
- **Accessibility.** Hero hidden from VoiceOver<br>Heading is one `.isHeader` element<br>Skip carries a hint<br>Dots announce "page n of 3"
- **Existing implementation.** `OnboardingView` + `OnboardingViewModel` + `SFPageDots` (footer, line ~162).
- **Remaining implementation.** **Verification only** — dot count, active treatment, tap-to-switch, swipe-never-completes, both languages. Do not rebuild the dots.
- **Current Swift paths.** `Features/Onboarding/OnboardingView.swift` · `Features/Onboarding/OnboardingViewModel.swift` · `DesignSystem/Components/SFPageDots.swift`
- **Target paths.** `Features/Onboarding/Views/` · `Features/Onboarding/ViewModels/`
- **Dependencies.** `Features/Onboarding/OnboardingPage`<br>`Features/Onboarding/OnboardingStore`
- **Pass scenario.** Three dots, active dot follows the page, Skip completes, button advances.
- **Fail scenario.** Swiping onto the last page completes onboarding; the dots disagree with the frame.
- **Acceptance criteria.** Screenshot and recorded pass/fail in the sprint log, both languages.

### 3. A03 · Onboarding — how it works — `84:42`

| Field | Value |
|---|---|
| F01 screen ID | **F01 A03** (feature-qualified — screen codes are feature-scoped, conflict C09) |
| Figma frame | `DARK_03_Onboarding_HowItWorks_Saleh_202300540` |
| Figma link | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=84-42) |
| Frame size | 390 × 844 · export 2× (780 × 1688) |
| Dark reference | [A03-onboarding-how-it-works-dark-84-42.png](../design/f01/A03-onboarding-how-it-works-dark-84-42.png) · sha256 `86655530cb6d` · already published, byte-identical · IDENTICAL |
| Light reference | [A03-onboarding-how-it-works-light-1-87.png](../design/f01/A03-onboarding-how-it-works-light-1-87.png) · node `1:87` · Approved — the vertical step list the app already renders |
| Specification | `docs/design/specifications/f01/DARK-03-Onboarding-HowItWorks-Saleh-202300540__84-42.json` · sha256 `65e3096d5d2e` |
| Verified scale | 54 nodes · 16 text nodes · 7 prototype reactions (observed) |
| Implementation | Implemented |
| Developer / tester | M1 Saleh / M3 Tasbeeh |
| Tasks | `T-F01-04` · `T2` |
| M03 status | IDENTICAL · canonical · approval `PENDING_REVIEW` |

- **Purpose.** Second onboarding page: show the four-step loop instead of a second paragraph.
- **Layout and hierarchy.** As A02, with `SFPipelineDiagram` in place of the body paragraph: upload → generate → plan → practise.
- **Components (all existing — reuse, do not rebuild).** `SFPipelineDiagram` (exists — **do not build a second diagram**)<br>`SFPageDots`<br>`SFPrimaryButton`
- **Colour and typography tokens.** As A02<br>rail `outline`, active node `primary`, step numbers in `caption`
- **Navigation.** Primary → page 3<br>Swipe → page change only
- **Prototype interactions.** Observed: page-level reactions only.
- **Business rules.** Four steps in the documented order.<br>One step = one accessible element.
- **States.** Static page.
- **RTL (Arabic).** Rail mirrors in Arabic; numerals stay Latin per the app convention.
- **Accessibility.** Each step announced as "Step n of 4. <title>. <body>."<br>Rail is decorative in the accessibility tree
- **Existing implementation.** `SFPipelineDiagram(steps: PipelineStep.all)` inside `OnboardingView` (line ~117).
- **Remaining implementation.** **Fidelity verification only.** The dark frame arranges the four nodes horizontally; the light frame `1:87` stacks them vertically at 44 pt. The component's vertical rail matches the **light** arrangement — an approved adaptation, not a defect. Record which appearance is the reference (T-F01-04).
- **Current Swift paths.** `DesignSystem/Components/SFPipelineDiagram.swift` (**stays**) · `Features/Onboarding/OnboardingView.swift`
- **Target paths.** usage moves with `OnboardingView` → `Views/`
- **Dependencies.** `DesignSystem/Components/SFPipelineDiagram`<br>`OnboardingPage` model
- **Pass scenario.** Four steps, correct order, legible at 390 pt and in Arabic.
- **Fail scenario.** Steps clipped, unreadable in Arabic, or a duplicate diagram added.
- **Acceptance criteria.** A side-by-side note against `84:42` recorded in this handover.

### 4. A04 · Onboarding — AI privacy — `84:69`

| Field | Value |
|---|---|
| F01 screen ID | **F01 A04** (feature-qualified — screen codes are feature-scoped, conflict C09) |
| Figma frame | `DARK_04_Onboarding_AIPrivacy_Saleh_202300540` |
| Figma link | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=84-69) |
| Frame size | 390 × 844 · export 2× (780 × 1688) |
| Dark reference | [A04-onboarding-ai-privacy-dark-84-69.png](../design/f01/A04-onboarding-ai-privacy-dark-84-69.png) · sha256 `342a21c5c309` · already published, byte-identical · IDENTICAL |
| Light reference | [A04-onboarding-ai-privacy-light-1-111.png](../design/f01/A04-onboarding-ai-privacy-light-1-111.png) · node `1:111` · Pending decision (D2) — its body is a third variant of the privacy claim |
| Specification | `docs/design/specifications/f01/DARK-04-Onboarding-AIPrivacy-Saleh-202300540__84-69.json` · sha256 `aa34550bff28` |
| Verified scale | 31 nodes · 4 text nodes · 5 prototype reactions (observed) |
| Implementation | Implemented — copy not approved |
| Developer / tester | M1 Saleh / M3 Tasbeeh |
| Tasks | `T-F01-B2` · `D2` |
| M03 status | IDENTICAL · canonical · approval `PENDING_REVIEW` |

- **Purpose.** Third onboarding page: state exactly one privacy policy and start the student.
- **Layout and hierarchy.** Shield symbol, headline, body, three claim rows in a `primaryContainer` card, primary CTA.
- **Components (all existing — reuse, do not rebuild).** Card container<br>Symbol rows (`lock.shield.fill`, `iphone`, `cloud`, `hand.raised.fill`)<br>`SFPrimaryButton`
- **Colour and typography tokens.** `primaryContainer` / `onPrimaryContainer`<br>`callout` for claims<br>`titleM` headline
- **Navigation.** CTA "Get started" → completes onboarding
- **Prototype interactions.** Observed: page-level reactions only.
- **Business rules.** The screen must state **one** policy. Today the body says material is "never uploaded to be processed" while claim 2 admits a cloud fallback.<br>`Core/AI/AIRouter` falls through to the cloud tiers and `GeminiCloudProvider` sends prompt text built from the material, so the current copy is **not** supported by the code.<br>This is a content rule, not a security control — enforcement lives in the router, not in the screen.
- **States.** Static page.
- **RTL (Arabic).** Claims wrap and mirror; card padding uses leading/trailing.
- **Accessibility.** Each claim is one combined element<br>Symbols decorative and hidden
- **Existing implementation.** Three claims: "Runs on your device", "Cloud, only when your device cannot", "Never used to train AI models".
- **Remaining implementation.** **Copy decision only (D2 / T-F01-B2).** The frame headline is "Your data stays yours"; the app reads "Your material stays yours". No code change is authorised before the ruling.
- **Current Swift paths.** `Features/Onboarding/OnboardingView.swift` · `Resources/en.lproj/Localizable.strings` (`onboarding.privacy.*`) · `Resources/ar.lproj/Localizable.strings`
- **Target paths.** `Features/Onboarding/Views/OnboardingView.swift`
- **Dependencies.** `Core/AI/AIRouter` (policy evidence)<br>`L10n`
- **Pass scenario.** All three claims render, wrap and mirror; the screen states one privacy policy.
- **Fail scenario.** Two visible claims contradict each other, or the copy promises on-device processing the router does not guarantee.
- **Acceptance criteria.** Owner-signed copy plus screenshots in both languages.

### 5. A05 · Sign up — email — `85:2`

| Field | Value |
|---|---|
| F01 screen ID | **F01 A05** (feature-qualified — screen codes are feature-scoped, conflict C09) |
| Figma frame | `DARK_05_SignUp_Email_Saleh_202300540` |
| Figma link | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-2) |
| Frame size | 390 × 844 · export 2× (780 × 1688) |
| Dark reference | [A05-signup-email-dark-85-2.png](../design/f01/A05-signup-email-dark-85-2.png) · sha256 `78f55d01e051` · already published, byte-identical · IDENTICAL |
| Light reference | [A05-signup-email-light-1-125.png](../design/f01/A05-signup-email-light-1-125.png) · node `1:125` · Approved except the legal links (D3); this frame has no name field |
| Specification | `docs/design/specifications/f01/DARK-05-SignUp-Email-Saleh-202300540__85-2.json` · sha256 `54b2dd8cacc9` |
| Verified scale | 44 nodes · 15 text nodes · 11 prototype reactions (observed) |
| Implementation | Implemented |
| Developer / tester | M1 Saleh / M3 Tasbeeh |
| Tasks | `T-F01-B1` · `T3` · `T6` · `D3` · `T-F01-06` |
| M03 status | IDENTICAL · canonical · approval `PENDING_REVIEW` |

- **Purpose.** Create a student account with email and password.
- **Layout and hierarchy.** Back affordance, title, name field, email field, password field with live rules + strength meter, primary "Create account", legal sentence.
- **Components (all existing — reuse, do not rebuild).** `SFTextField`<br>`SFPasswordField`<br>`SFPasswordStrengthMeter`<br>`SFPrimaryButton`<br>`SFErrorBanner`
- **Colour and typography tokens.** `danger` for errors, `errorText` for field feedback<br>`callout` for legal<br>`textTertiary` only for disabled affordances
- **Navigation.** Success → A06<br>Back → wherever the flow was entered
- **Prototype interactions.** Observed: "Create account" and the legal sentence carry reactions; the legal links are inert in the app.
- **Business rules.** Name is **required** — the dark frame says optional (approved update, frame not redrawn, T6).<br>Password: minimum length, a number, **a symbol** (`Core/Auth/PasswordStrength`); the frame shows "uppercase" and is outdated.<br>No role, no plan, and no "Continue with Apple" is sent or offered (Guideline 4.8; `firestore.rules` pins `role`).<br>Submitting twice must not create two requests.
- **States.** Idle<br>typing (rules tick live)<br>submitting (busy, single-flight)<br>error (`SFErrorBanner`)<br>success → A06
- **RTL (Arabic).** Single-sentence legal string; never split into an HStack.
- **Accessibility.** Legal sentence is one attributed string so Arabic order holds<br>Each password rule announces met / not met<br>44 pt targets
- **Existing implementation.** `SignUpView` + `SignUpViewModel`; live rules and strength meter.
- **Remaining implementation.** Inert legal links (T-F01-B1 / T3 / D3) and two **Figma Update Required** frame details (T6).
- **Current Swift paths.** `Features/Auth/SignUpView.swift` · `Features/Auth/SignUpViewModel.swift` · `Core/Auth/PasswordStrength.swift` (**stays**)
- **Target paths.** `Features/Auth/Views/` · `Features/Auth/ViewModels/`
- **Dependencies.** `Core/Auth/AuthService`<br>`Core/Auth/PasswordStrength`<br>`L10n` (`auth.*`)
- **Pass scenario.** Rules tick as typed; invalid submit shows inline errors; valid submit reaches A06; links open the documents once D3 lands.
- **Fail scenario.** Legal text that looks tappable and is not; errors only after submit with no field marking.
- **Acceptance criteria.** Both languages and appearances, VoiceOver reads the rules, legal decision recorded.

### 6. A06 · Verify email — `85:27`

| Field | Value |
|---|---|
| F01 screen ID | **F01 A06** (feature-qualified — screen codes are feature-scoped, conflict C09) |
| Figma frame | `DARK_06_SignUp_OTP_Verify_Saleh_202300540` |
| Figma link | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-27) |
| Frame size | 390 × 844 · export 2× (780 × 1688) |
| Dark reference | [A06-verify-email-dark-85-27.png](../design/f01/A06-verify-email-dark-85-27.png) · sha256 `bbc6cfbc3edb` · already published, byte-identical · IDENTICAL |
| Light reference | [A06-verify-email-light-1-147.png](../design/f01/A06-verify-email-light-1-147.png) · node `1:147` · Approved and current — the link flow; only the dark frame is outdated |
| Specification | `docs/design/specifications/f01/DARK-06-SignUp-OTP-Verify-Saleh-202300540__85-27.json` · sha256 `c319dd29be42` |
| Verified scale | 36 nodes · 12 text nodes · 7 prototype reactions (observed) |
| Implementation | Implemented as an emailed link (approved deviation) |
| Developer / tester | M1 Saleh / M3 Tasbeeh |
| Tasks | `T-F01-05` · `T5` |
| M03 status | IDENTICAL · canonical · approval `PENDING_REVIEW` |

- **Purpose.** Tell the student a verification link was sent and let them re-check without leaving the app.
- **Layout and hierarchy.** The address the link went to, "check your inbox / spam" guidance, primary re-check, resend row with countdown, "use a different address" sign-out.<br>The dark frame draws six OTP boxes — **superseded**; the light frame already draws this link flow.
- **Components (all existing — reuse, do not rebuild).** `SFDetailRow` for the address<br>`SFPrimaryButton`<br>Secondary text button<br>`SFErrorBanner`
- **Colour and typography tokens.** `primary` link and button<br>`textSecondary` guidance<br>`mono` only if a code is ever shown — it is not
- **Navigation.** Re-check → profile wizard when verified<br>Sign-out → A07
- **Prototype interactions.** Observed: re-check, resend and sign-out carry reactions; the OTP boxes carry none that apply to the approved flow.
- **Business rules.** Verification state comes from the server re-query, never from a client flag or a cached token.<br>Resend is disabled while the countdown runs; the countdown is visible.<br>"Use a different address" signs out so the wrong account is not left signed in.<br>No OTP is authorised: Firebase email/password verification is a link.
- **States.** Waiting<br>checking<br>still unverified (with resend)<br>verified → wizard<br>error (`SFErrorBanner`)
- **RTL (Arabic).** Address renders LTR inside RTL text per the locale rule; guidance mirrors.
- **Accessibility.** Countdown announced politely, not as an alert<br>Address is selectable and read as one element
- **Existing implementation.** `EmailVerificationView` + `EmailVerificationViewModel`; countdown, re-check, sign-out.
- **Remaining implementation.** **Figma Update Required** — redraw dark `85:27` to the link flow (T5). No OTP work is authorised.
- **Current Swift paths.** `Features/Auth/EmailVerificationView.swift` · `Features/Auth/EmailVerificationViewModel.swift`
- **Target paths.** `Features/Auth/Views/` · `Features/Auth/ViewModels/`
- **Dependencies.** `Core/Auth/AuthService` (re-query + resend)<br>`Core/State/AppError`
- **Pass scenario.** Re-check advances only when the server says verified; resend is rate-limited visibly; a wrong address can sign out.
- **Fail scenario.** The screen claims verified while the token is still unverified, or the countdown can be bypassed.
- **Acceptance criteria.** Real inbox round-trip on device, both languages; pass/fail recorded with screenshots.

### 7. A07 · Log in — `85:44`

| Field | Value |
|---|---|
| F01 screen ID | **F01 A07** (feature-qualified — screen codes are feature-scoped, conflict C09) |
| Figma frame | `DARK_07_Login_Saleh_202300540` |
| Figma link | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-44) |
| Frame size | 390 × 844 · export 2× (780 × 1688) |
| Dark reference | [A07-login-dark-85-44.png](../design/f01/A07-login-dark-85-44.png) · sha256 `ca5566818534` · already published, byte-identical · IDENTICAL |
| Light reference | [A07-login-light-1-161.png](../design/f01/A07-login-light-1-161.png) · node `1:161` · Approved, with a Face ID control that is an approved deferral — do not build it as a dead control |
| Specification | `docs/design/specifications/f01/DARK-07-Login-Saleh-202300540__85-44.json` · sha256 `dd36d4dfa3e4` |
| Verified scale | 31 nodes · 10 text nodes · 8 prototype reactions (observed) |
| Implementation | Implemented |
| Developer / tester | M1 Saleh / M3 Tasbeeh |
| Tasks | `T-F01-06` |
| M03 status | IDENTICAL · canonical · approval `PENDING_REVIEW` |

- **Purpose.** Sign an existing student in with email and password.
- **Layout and hierarchy.** Title, email + password, "Forgot password?" row, error banner slot, primary "Log in", sign-up link.
- **Components (all existing — reuse, do not rebuild).** `SFTextField`<br>`SFPasswordField`<br>`SFErrorBanner`<br>`SFPrimaryButton`
- **Colour and typography tokens.** `primary` link ("Forgot password?")<br>`errorText` banner title on its tint<br>`body` fields
- **Navigation.** Success → onboarding (first run) or home<br>Forgot → A08<br>Sign-up → A05
- **Prototype interactions.** Observed: "Log in", "Forgot password?" and the sign-up link carry reactions; the light frame's Face ID block has no approved requirement.
- **Business rules.** Both fields required.<br>Credential errors appear **as a banner**, never attached to a field — that distinction is what stops a student hunting the form.<br>One submit in flight at a time.<br>Editing a field clears the banner.
- **States.** Idle<br>submitting<br>error banner (wrong credentials · rate-limited · offline)<br>success
- **RTL (Arabic).** Email renders LTR; surrounding labels mirror.
- **Accessibility.** Banner announced once and dismissible<br>44 pt targets<br>Password field labelled, not placeholder-only
- **Existing implementation.** `LoginView` + `LoginViewModel`.
- **Remaining implementation.** None. **Face ID is an approved deferral** (P1: `LocalAuthentication` + Keychain policy) and must not ship as a dead control.
- **Current Swift paths.** `Features/Auth/LoginView.swift` · `Features/Auth/LoginViewModel.swift`
- **Target paths.** `Features/Auth/Views/` · `Features/Auth/ViewModels/`
- **Dependencies.** `Core/Auth/AuthService`<br>`Core/State/AppError`<br>`Core/Localisation/L10n`
- **Pass scenario.** Wrong password shows one banner; correct credentials reach the right destination; editing clears the banner.
- **Fail scenario.** A credentials error attached to a field, or a double submit firing two requests.
- **Acceptance criteria.** Error banner in both languages (depends on the localised `AppError`); screenshots recorded.

### 8. A08 · Forgot password — request — `85:67`

| Field | Value |
|---|---|
| F01 screen ID | **F01 A08** (feature-qualified — screen codes are feature-scoped, conflict C09) |
| Figma frame | `DARK_08_ForgotPassword_Request_Saleh_202300540` |
| Figma link | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-67) |
| Frame size | 390 × 844 · export 2× (780 × 1688) |
| Dark reference | [A08-forgot-password-request-dark-85-67.png](../design/f01/A08-forgot-password-request-dark-85-67.png) · sha256 `cf97f97a1706` · already published, byte-identical · IDENTICAL |
| Light reference | [A08-forgot-password-request-light-1-181.png](../design/f01/A08-forgot-password-request-light-1-181.png) · node `1:181` · Approved |
| Specification | `docs/design/specifications/f01/DARK-08-ForgotPassword-Request-Saleh-202300540__85-67.json` · sha256 `ebf8cb34d191` |
| Verified scale | 26 nodes · 7 text nodes · 6 prototype reactions (observed) |
| Implementation | Implemented |
| Developer / tester | M1 Saleh / M3 Tasbeeh |
| Tasks | none |
| M03 status | IDENTICAL · canonical · approval `PENDING_REVIEW` |

- **Purpose.** Send a reset link without revealing whether an account exists.
- **Layout and hierarchy.** Title, guidance, email field, primary "Send reset link"; on success the form is replaced by a confirmation.
- **Components (all existing — reuse, do not rebuild).** `SFTextField`<br>`SFPrimaryButton`<br>Confirmation block in the `SFEmptyStateView` style
- **Colour and typography tokens.** `primary` button<br>`textSecondary` guidance<br>`successText` for the confirmation tick, not `success` as text
- **Navigation.** Success stays on screen<br>Back → A07
- **Prototype interactions.** Observed: "Send reset link" carries a reaction; the confirmation is the same frame state.
- **Business rules.** Email format only — no existence check is performed or implied.<br>**The confirmation must be identical for known and unknown addresses** (no account enumeration).<br>Sending cannot be spammed; the provider rate limit surfaces as an `AppError`, not a different message.
- **States.** Idle<br>submitting<br>sent<br>error
- **RTL (Arabic).** Copy mirrors; the email field stays LTR.
- **Accessibility.** Confirmation announced as a status change<br>Guidance names where the reset completes
- **Existing implementation.** `ForgotPasswordView` + `ForgotPasswordViewModel`; the confirmation already says the reset completes on the provider's page.
- **Remaining implementation.** None.
- **Current Swift paths.** `Features/Auth/ForgotPasswordView.swift` · `Features/Auth/ForgotPasswordViewModel.swift`
- **Target paths.** `Features/Auth/Views/` · `Features/Auth/ViewModels/`
- **Dependencies.** `Core/Auth/AuthService.sendPasswordReset`<br>`Core/State/AppError`
- **Pass scenario.** Sends once, shows the same confirmation for any address, cannot be spammed.
- **Fail scenario.** Different wording reveals whether an account exists.
- **Acceptance criteria.** Verified against a real unknown address and a real account.

### 9. A09 · Forgot password — confirm — `85:85`

| Field | Value |
|---|---|
| F01 screen ID | **F01 A09** (feature-qualified — screen codes are feature-scoped, conflict C09) |
| Figma frame | `DARK_09_ForgotPassword_Confirm_Saleh_202300540` |
| Figma link | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-85) |
| Frame size | 390 × 844 · export 2× (780 × 1688) |
| Dark reference | [A09-forgot-password-confirm-dark-85-85.png](../design/f01/A09-forgot-password-confirm-dark-85-85.png) · sha256 `0c4734207589` · already published, byte-identical · IDENTICAL |
| Light reference | [A09-forgot-password-confirm-light-1-196.png](../design/f01/A09-forgot-password-confirm-light-1-196.png) · node `1:196` · Approved deferral reference — the frame is a sent-confirmation, matching the hosted-page reality |
| Specification | `docs/design/specifications/f01/DARK-09-ForgotPassword-Confirm-Saleh-202300540__85-85.json` · sha256 `e19201995c3f` |
| Verified scale | 28 nodes · 6 text nodes · 6 prototype reactions (observed) |
| Implementation | Absent by decision — approved deviation |
| Developer / tester | M1 Saleh / M3 Tasbeeh |
| Tasks | none |
| M03 status | IDENTICAL · canonical · approval `PENDING_REVIEW` |

- **Purpose.** Represent where the password is actually reset: the provider's hosted page, opened from the emailed link.
- **Layout and hierarchy.** The dark frame draws an in-app reset form; the light frame `1:196` draws a sent-confirmation ("Check your inbox", "Back to log in"), which matches the shipped behaviour.
- **Components (all existing — reuse, do not rebuild).** None in-app — the reset happens outside the app
- **Colour and typography tokens.** Not applicable to the app; the frame's tokens are documentation only
- **Navigation.** Email link → provider hosted page → A07
- **Prototype interactions.** Observed: the frame links back to login; that path is the provider page, not an app route.
- **Business rules.** The new password never passes through the app: an in-app reset needs `oobCode` deep linking, an associated domain and a paid Apple Developer account (`docs/09` R22).<br>A08's confirmation must keep telling the student where the reset happens.
- **States.** Not applicable — no in-app screen.
- **RTL (Arabic).** Not applicable in-app.
- **Accessibility.** Not applicable in-app.
- **Existing implementation.** Absent by decision.
- **Remaining implementation.** **Nothing to build.** The deviation stays documented.
- **Current Swift paths.** none (absent by decision)
- **Target paths.** none
- **Dependencies.** `docs/09` R22 (associated domain / paid-account blocker)
- **Pass scenario.** The deviation stays documented and A08 names the hosted page.
- **Fail scenario.** An in-app reset form is built to match the dark frame.
- **Acceptance criteria.** The deviation is still recorded and no reset screen exists in the app.

### 10. A10 · Role select — `85:99`

| Field | Value |
|---|---|
| F01 screen ID | **F01 A10** (feature-qualified — screen codes are feature-scoped, conflict C09) |
| Figma frame | `DARK_10_RoleSelect_Saleh_202300540` |
| Figma link | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-99) |
| Frame size | 390 × 844 · export 2× (780 × 1688) |
| Dark reference | [A10-role-select-dark-85-99.png](../design/f01/A10-role-select-dark-85-99.png) · sha256 `d2d7a478a8a6` · already published, byte-identical · IDENTICAL |
| Light reference | [A10-role-select-light-1-207.png](../design/f01/A10-role-select-light-1-207.png) · node `1:207` · Approved deviation reference (Q13) — it already reads "Continue as student" |
| Specification | `docs/design/specifications/f01/DARK-10-RoleSelect-Saleh-202300540__85-99.json` · sha256 `f5849efd8018` |
| Verified scale | 64 nodes · 16 text nodes · 8 prototype reactions (observed) |
| Implementation | Absent by decision — approved deviation (docs/09 Q13) |
| Developer / tester | M1 Saleh / M3 Tasbeeh |
| Tasks | `T-F01-06` · `D5` |
| M03 status | IDENTICAL · canonical · approval `PENDING_REVIEW` |

- **Purpose.** Appear in the prototype as the documented role step, which the shipped app deliberately does not have.
- **Layout and hierarchy.** Three tappable role cards (Student / Tutor / Admin) with icon, title and a "what you'll get" line; the light frame replaces them with a single "Continue as student" CTA.
- **Components (all existing — reuse, do not rebuild).** Prototype-only cards — no app component is required
- **Colour and typography tokens.** `surfaceVariant` cards, `primary` selection<br>`titleM` card titles, `callout` micro-copy
- **Navigation.** Prototype: card → role home. App: the step does not exist.
- **Prototype interactions.** Observed: the cards carry prototype reactions (8). They demonstrate a flow the app must not implement.
- **Business rules.** `role` is server-owned: `firestore.rules` accepts only `role == "student"` on create, pins it with `keeps("role")` on update, and omits it from `editableProfileFields()`.<br>Roles arrive as **custom claims** written out of band; `CustomClaims` is read-only on the client.<br>Every account is created free student. **No role step may be added** and nothing may write `role` (doc 19 §16).<br>The demo role switcher is DEBUG-only tooling, not a student-facing screen.
- **States.** Prototype-only. No app state.
- **RTL (Arabic).** Cards mirror in the prototype; not applicable in-app.
- **Accessibility.** Not applicable in-app.
- **Existing implementation.** Absent by decision. The four role variants below (`10b`–`10f`) are prototype evidence only.
- **Remaining implementation.** **Nothing to build.** Any task that adds a role picker is out of scope, not a smaller version of one.
- **Current Swift paths.** `Core/Auth/CustomClaims.swift` (read-only claims) · `Features/Auth/DeveloperAccountSwitcher.swift` (DEBUG only)
- **Target paths.** none
- **Dependencies.** `firestore.rules` (role pinning)<br>`Core/Auth/CustomClaims`
- **Pass scenario.** No path in the app writes `role`; `CustomClaims` stays read-only; demo roles come from the console.
- **Fail scenario.** A role card, a `role` write, or a client-side claim override appears anywhere.
- **Acceptance criteria.** A guard test proves sign-up sends no role (T-F01-06) and the deviation stays recorded.

## 10. Screen specifications — group B and group M

**B02 belongs to F03, B03 to F06, and B04's destination to F07.** Screen development is M1's; feature ownership and testing stay with those features (doc 02 §7). Do not reassign them.

### 11. B01 · Profile setup — academic — `85:123`

| Field | Value |
|---|---|
| F01 screen ID | **F01 B01** (feature-qualified — screen codes are feature-scoped, conflict C09) |
| Figma frame | `DARK_11_ProfileSetup_Academic_Saleh_202300540` |
| Figma link | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-123) |
| Frame size | 390 × 844 · export 2× (780 × 1688) |
| Dark reference | [B01-profile-setup-academic-dark-85-123.png](../design/f01/B01-profile-setup-academic-dark-85-123.png) · sha256 `35703c23bfd3` · already published, byte-identical · IDENTICAL |
| Light reference | [B01-profile-setup-academic-light-1-228.png](../design/f01/B01-profile-setup-academic-light-1-228.png) · node `1:228` · Approved |
| Specification | `docs/design/specifications/f01/DARK-11-ProfileSetup-Academic-Saleh-202300540__85-123.json` · sha256 `527c56e8052f` |
| Verified scale | 81 nodes · 26 text nodes · 40 prototype reactions (observed) |
| Implementation | Implemented |
| Developer / tester | M1 Saleh / M3 Tasbeeh |
| Tasks | `T-F01-B4` |
| M03 status | IDENTICAL · canonical · approval `PENDING_REVIEW` |

- **Purpose.** Collect institution, major, year and subjects, allowing free text rather than a fixed list.
- **Layout and hierarchy.** Step header with progress, institution field, major field, year segmented control, subject chips + add-a-subject row, primary Continue.
- **Components (all existing — reuse, do not rebuild).** `SFTextField`<br>`SFSegmentedField`<br>`SFChoiceChip`<br>`SFChipFlow`<br>`SFPrimaryButton`
- **Colour and typography tokens.** `primaryContainer` selected chip with `onPrimaryContainer` label (never colour alone — a checkmark accompanies selection)<br>`outline` field borders<br>`subhead` step header
- **Navigation.** Continue → B02<br>Back → flow start
- **Prototype interactions.** Observed: 40 prototype reactions on the frame — the densest F01 frame; they cover chip taps and Continue, not validation.
- **Business rules.** Institution and major are required; at least one subject is required.<br>A typed subject's **name is its stored id** — there is no institutional catalogue to key against.<br>A typed name matching a known course selects that course instead of creating a near-duplicate.<br>Catalogue entries are quick-picks only; a typed institution is stored verbatim (`docs/09` Q10).
- **States.** Idle<br>partial<br>validation error (field-level)<br>submitting
- **RTL (Arabic).** Chip flow wraps right-to-left; Latin course codes stay LTR inside the chip.
- **Accessibility.** Chips wrap and mirror<br>Segmented control announces the selected option<br>Progress header is a status element
- **Existing implementation.** `ProfileSetupAcademicView` + `ProfileSetupAcademicViewModel`.
- **Remaining implementation.** None in the screen. The starter catalogue is deliberate (Q10); `IT8108` is offered by course code.
- **Current Swift paths.** `Features/ProfileSetup/ProfileSetupAcademicView.swift` · `Features/ProfileSetup/ProfileSetupAcademicViewModel.swift` · `Features/ProfileSetup/ProfileSetupAnswers.swift`
- **Target paths.** `Features/ProfileSetup/Views/` · `Features/ProfileSetup/ViewModels/`
- **Dependencies.** `Core/Profile/ProfileService`<br>`Features/ProfileSetup/ProfileSetupAnswers`
- **Pass scenario.** A free-text institution and subjects save as typed; Continue enforces the minimums.
- **Fail scenario.** A typed institution is rejected because it is not in the catalogue.
- **Acceptance criteria.** Round-trip through Firestore and back into B04's summary.

### 12. B02 · Profile setup — learning style — `85:157`

| Field | Value |
|---|---|
| F01 screen ID | **F01 B02** (feature-qualified — screen codes are feature-scoped, conflict C09) |
| Figma frame | `DARK_12_ProfileSetup_LearningStyle_Saleh_202300540` |
| Figma link | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-157) |
| Frame size | 390 × 844 · export 2× (780 × 1688) |
| Dark reference | [B02-profile-setup-learning-style-dark-85-157.png](../design/f01/B02-profile-setup-learning-style-dark-85-157.png) · sha256 `d195dd63e15a` · already published, byte-identical · IDENTICAL |
| Light reference | [B02-profile-setup-learning-style-light-1-259.png](../design/f01/B02-profile-setup-learning-style-light-1-259.png) · node `1:259` · Approved |
| Specification | `docs/design/specifications/f01/DARK-12-ProfileSetup-LearningStyle-Saleh-202300540__85-157.json` · sha256 `fb8422083a3e` |
| Verified scale | 124 nodes · 20 text nodes · 104 prototype reactions (observed) |
| Implementation | Implemented |
| Developer / tester | M1 Saleh / M3 Tasbeeh |
| Tasks | `T-F01-B4` |
| M03 status | IDENTICAL · canonical · approval `PENDING_REVIEW` |

- **Purpose.** Capture one learning-style preference for F03's prompt builder to consume.
- **Layout and hierarchy.** Four selectable cards (Visual / Verbal / Read-Write / Kinesthetic), each with a written preview line, primary Continue.
- **Components (all existing — reuse, do not rebuild).** `SFRadioCard`<br>`SFPrimaryButton`
- **Colour and typography tokens.** Selected state = border + checkmark, never colour alone<br>`titleS` card title, `callout` preview line
- **Navigation.** Continue → B03
- **Prototype interactions.** Observed: 104 prototype reactions — the highest count in F01; card taps and Continue only.
- **Business rules.** Exactly one style may be selected.<br>Continue is disabled until a style is chosen.<br>The stored value must be one F03's prompt builder understands — agree the enum with M2 before changing it.
- **States.** None selected<br>selected<br>submitting
- **RTL (Arabic).** Cards mirror; the preview line wraps inside the card.
- **Accessibility.** Each card is one element with its selected state announced<br>Written preview read with the title
- **Existing implementation.** `ProfileSetupLearningStyleView` + view model; a **written** preview rather than a rendered sample (a real preview would spend an AI generation the Simulator cannot run).
- **Remaining implementation.** None. **Feature dependency F03** — confirm the enum with M2.
- **Current Swift paths.** `Features/ProfileSetup/ProfileSetupLearningStyleView.swift` · `Features/ProfileSetup/ProfileSetupLearningStyleViewModel.swift`
- **Target paths.** `Features/ProfileSetup/Views/` · `Features/ProfileSetup/ViewModels/`
- **Dependencies.** `Core/Profile/ProfileService`<br>F03 prompt builder (M2)
- **Pass scenario.** Four cards, one choice, Continue advances, F03 receives the value.
- **Fail scenario.** A style is offered that F03 does not understand.
- **Acceptance criteria.** The chosen style appears in B04 and in F03's request payload.

### 13. B03 · Profile setup — study goals — `85:185`

| Field | Value |
|---|---|
| F01 screen ID | **F01 B03** (feature-qualified — screen codes are feature-scoped, conflict C09) |
| Figma frame | `DARK_13_ProfileSetup_StudyGoals_Saleh_202300540` |
| Figma link | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-185) |
| Frame size | 390 × 844 · export 2× (780 × 1688) |
| Dark reference | [B03-profile-setup-study-goals-dark-85-185.png](../design/f01/B03-profile-setup-study-goals-dark-85-185.png) · sha256 `7ede9b71e14e` · already published, byte-identical · IDENTICAL |
| Light reference | [B03-profile-setup-study-goals-light-1-284.png](../design/f01/B03-profile-setup-study-goals-light-1-284.png) · node `1:284` · Approved in part — it contains an Exam dates control the approved decision defers (Q11); do not build it |
| Specification | `docs/design/specifications/f01/DARK-13-ProfileSetup-StudyGoals-Saleh-202300540__85-185.json` · sha256 `8686f27ca8a5` |
| Verified scale | 77 nodes · 20 text nodes · 45 prototype reactions (observed) |
| Implementation | Implemented |
| Developer / tester | M1 Saleh / M3 Tasbeeh |
| Tasks | `T-F01-B4` |
| M03 status | IDENTICAL · canonical · approval `PENDING_REVIEW` |

- **Purpose.** Capture weekly study hours and a target grade for F06's planner to consume.
- **Layout and hierarchy.** Weekly-hours slider, target-grade selector, primary Finish setup.
- **Components (all existing — reuse, do not rebuild).** `SFSlider`<br>`SFSegmentedField`<br>`SFPrimaryButton`
- **Colour and typography tokens.** `primary` slider track<br>`titleS` value readout<br>`footnote` helper text
- **Navigation.** Finish → B04 (the wizard's last step)
- **Prototype interactions.** Observed: 45 prototype reactions; the frame also wires an "Add exam date" control that must not be built.
- **Business rules.** Hours range 1–40, default 12 (`docs/09` Q11).<br>Target grade A–D is a **marked placeholder scale** (`docs/09` Q12), not a real grade vocabulary.<br>Both fields are written to `users/{uid}`: `weeklyStudyGoalHours` (already allowlisted) and `targetGrade` (allowlisted in the same change).<br>Exam-date pickers are deliberately absent: exam dates are per-course and belong to F06.
- **States.** Default (12 h/week)<br>editing<br>submitting
- **RTL (Arabic).** Slider direction mirrors in Arabic while the numeric value stays LTR.
- **Accessibility.** Slider announces value and unit<br>Grade selector announces the selected option
- **Existing implementation.** `ProfileSetupStudyGoalsView` + view model. **Approved deferral:** the exam-date pickers (Q11).
- **Remaining implementation.** **Feature dependency, not a screen gap: F06** — both answers are stored and nothing reads them yet.
- **Current Swift paths.** `Features/ProfileSetup/ProfileSetupStudyGoalsView.swift` · `Features/ProfileSetup/ProfileSetupStudyGoalsViewModel.swift`
- **Target paths.** `Features/ProfileSetup/Views/` · `Features/ProfileSetup/ViewModels/`
- **Dependencies.** `Core/Profile/ProfileService`<br>F06 planner (M3)
- **Pass scenario.** Values persist and F06 can read them once the planner lands.
- **Fail scenario.** The fields are captured in a shape F06 cannot consume, or an exam-date control appears.
- **Acceptance criteria.** Stored values agreed with M3 and recorded in F06's handover.

### 14. B04 · Profile setup — complete — `85:214`

| Field | Value |
|---|---|
| F01 screen ID | **F01 B04** (feature-qualified — screen codes are feature-scoped, conflict C09) |
| Figma frame | `DARK_14_ProfileSetup_Complete_Saleh_202300540` |
| Figma link | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-214) |
| Frame size | 390 × 844 · export 2× (780 × 1688) |
| Dark reference | [B04-profile-setup-complete-dark-85-214.png](../design/f01/B04-profile-setup-complete-dark-85-214.png) · sha256 `a591215e3ee7` · already published, byte-identical · IDENTICAL |
| Light reference | [B04-profile-setup-complete-light-1-310.png](../design/f01/B04-profile-setup-complete-light-1-310.png) · node `1:310` · Approved |
| Specification | `docs/design/specifications/f01/DARK-14-ProfileSetup-Complete-Saleh-202300540__85-214.json` · sha256 `9157894d7409` |
| Verified scale | 56 nodes · 18 text nodes · 37 prototype reactions (observed) |
| Implementation | Implemented |
| Developer / tester | M1 Saleh / M3 Tasbeeh |
| Tasks | `T-F01-B4` |
| M03 status | IDENTICAL · canonical · approval `PENDING_REVIEW` |

- **Purpose.** Confirm the wizard, echo the student's own answers, and hand off to the app.
- **Layout and hierarchy.** Success celebration, choice summary list, primary "Go to dashboard".
- **Components (all existing — reuse, do not rebuild).** `SFDetailRow` rows<br>`SFPrimaryButton`
- **Colour and typography tokens.** Success accents from `ColorTokens`<br>`titleL` celebration headline<br>`textSecondary` summary values
- **Navigation.** Primary → **currently the signed-in home** (B05 is F07's screen and does not exist yet)
- **Prototype interactions.** Observed: 37 prototype reactions; the primary button links to a role home that the app reaches differently.
- **Business rules.** The summary is built from `ProfileSetupAnswers` — it echoes what the student entered and never re-derives defaults.<br>Course ids resolve back to names through the same catalogue B01 offers; an unknown id is shown as the id, never a guessed name.<br>The primary label stays "Go to dashboard" because that is where the flow goes once B05 exists.
- **States.** Summary (read-only). No loading state, no validation.
- **RTL (Arabic).** Rows mirror; values (numbers, course codes) stay LTR.
- **Accessibility.** Summary is a list of rows<br>Celebration is decorative and hidden
- **Existing implementation.** `ProfileSetupCompleteView` + view model.
- **Remaining implementation.** **F07 dependency (T-F01-B4)** — re-point the button when B05 lands.
- **Current Swift paths.** `Features/ProfileSetup/ProfileSetupCompleteView.swift` · `Features/ProfileSetup/ProfileSetupCompleteViewModel.swift` · `App/RootView.swift` (destination)
- **Target paths.** `Features/ProfileSetup/Views/` · `Features/ProfileSetup/ViewModels/`
- **Dependencies.** `ProfileSetupAnswers`<br>`Core/Profile/ProfileService`<br>F07 `B05` (M3)
- **Pass scenario.** The summary matches what the student entered at every step.
- **Fail scenario.** The summary re-derives defaults instead of echoing answers.
- **Acceptance criteria.** All four steps' answers visible and correct in both languages.

### 15. M14 · Logout confirmation — shared state screen — `85:2527`

| Field | Value |
|---|---|
| F01 screen ID | **F01 M14** (feature-qualified — screen codes are feature-scoped, conflict C09) |
| Figma frame | `DARK_141_Logout_Confirm_Saleh_202300540` |
| Figma link | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-2527) |
| Frame size | 390 × 844 · export 2× (780 × 1688) |
| Dark reference | [M14-logout-confirm-dark-85-2527.png](../design/f01/M14-logout-confirm-dark-85-2527.png) · sha256 `dc0a13c00415` · already published, byte-identical · IDENTICAL |
| Light reference | [M14-logout-confirm-light-archived-1-882.png](../design/f01/M14-logout-confirm-light-archived-1-882.png) · node `1:882` · Archived light reference exported; not a scope decision |
| Specification | `docs/design/specifications/f01/DARK-141-Logout-Confirm-Saleh-202300540__85-2527.json` · sha256 `14f01782dabb` |
| Verified scale | 16 nodes · 5 text nodes · 5 prototype reactions (observed) |
| Implementation | Missing — sign-out functionality exists, the confirmation does not |
| Developer / tester | M1 Saleh / M3 Tasbeeh |
| Tasks | `T-F01-01` · `T-F01-B3` · `T4` · `D4` |
| M03 status | IDENTICAL · canonical · approval `PENDING_REVIEW` |

- **Purpose.** Prevent accidental session loss: ask before ending the session, and offer to keep offline copies.
- **Layout and hierarchy.** A confirmation dialog (title, destructive "Sign out", Cancel) over the Settings screen.
- **Components (all existing — reuse, do not rebuild).** SwiftUI `confirmationDialog` / `alert` — no new design-system component
- **Colour and typography tokens.** Destructive role with `error` fill + `onDanger` label<br>Cancel is the safe default
- **Navigation.** Settings → Sign out → dialog → confirm → A07<br>Cancel → back to Settings
- **Prototype interactions.** Observed: 5 prototype reactions; they demonstrate the dialog, not the retention rule.
- **Business rules.** Cancel performs **no** call: the session and every cached value survive.<br>Confirm ends exactly one session; it must not double-fire.<br>The "keep offline copies?" control ships only with a real offline-copy capability (D4); a disabled control without one is not acceptable either.<br>Sign-out must clear `profileStatus` as well as the session, so the next cold start has no log-in flash.
- **States.** Dialog presented<br>confirming (progress)<br>cancelled<br>signed out
- **RTL (Arabic).** Dialog mirrors; the action labels are localised in both catalogues.
- **Accessibility.** Destructive action labelled, not colour-only<br>Dialog title read first; Cancel reachable first
- **Existing implementation.** `Features/Notifications/SettingsView.swift` calls `signOut()` **directly** — one tap ends the session. Sign-out functionality itself works; the confirmation is missing.
- **Remaining implementation.** **The confirmation dialog (T-F01-01)** in both languages, destructive-styled (T4). The copies control waits on D4.
- **Current Swift paths.** `ios/StudyForge/StudyForge/Features/Notifications/SettingsView.swift` (**F14's folder** — coordinate, ownership does not move)
- **Target paths.** same file; optional `Features/Auth/SignOutConfirmation.swift` view
- **Dependencies.** `Core/Auth/AuthService.signOut`<br>`App/AppContainer` (profile status reset)<br>F14 owns the Settings host
- **Pass scenario.** Tap → dialog; Cancel keeps the session and returns to Settings; confirm ends the session once.
- **Fail scenario.** A single tap signs out with no confirmation, or Cancel still signs out.
- **Acceptance criteria.** Dialog present in both languages with a destructive label; the copies decision recorded (D4).

## 11. Navigation and prototype interactions

**Approved app routing (what the code must do)** — observed frame wiring is listed beside it so the two cannot be confused:

| From | Approved destination | Observed in the frame |
|---|---|---|
| A01 Splash | one of: onboarding · A07 · signed-in home (decided by the session) | reactions present, not exercised |
| A02–A04 pager | page advance · Skip → onboarding complete → A05 | Skip/primary wired; swipe is component behaviour |
| A05 Sign up | success → A06 | "Create account" + legal sentence wired |
| A06 Verify | verified → wizard · sign-out → A07 | re-check, resend, sign-out wired |
| A07 Log in | first run → onboarding · returning → home · forgot → A08 · sign-up → A05 | login/forgot/sign-up wired; **Face ID block is not required** |
| A08 Forgot request | stays on the confirmation · back → A07 | send wired |
| A09 Reset | **no in-app route** — email link → provider page → A07 | frame links to login |
| A10 Role select | **no app route** — the step does not exist | **8 prototype reactions over a prohibited flow** |
| B01 → B02 → B03 → B04 | linear wizard; B03 Finish → B04 | chip/Continue wiring (40 / 104 / 45 reactions) |
| B04 Complete | "Go to dashboard" → **currently the signed-in home**; → B05 when F07 lands | 37 reactions to a role home |
| M14 dialog | Cancel → Settings · Sign out → A07 | 5 reactions |

**The rule that matters:** a prototype reaction is evidence that a reviewer can click through the file. It is **not** evidence of a requirement, an enforcement rule, or shipped behaviour — A10 is the proof: eight working connections over a flow the app must never implement.

## 12. State coverage matrix

Required states per screen, and what the source does today. Empty cells are **not** implied coverage — they are states the screen does not have by design.

| Screen | Loading | Empty | Success | Validation / error | Notes |
|---|---|---|---|---|---|
| A01 | yes | — | — | — | a failed session read is the root's concern |
| A02–A04 | — | — | — | — | static pages |
| A05 | submit busy | — | → A06 | field rules + banner | single-flight submit |
| A06 | checking | — | verified → wizard | banner + countdown | server is the source of truth |
| A07 | submit busy | — | → destination | banner only | never a field error for credentials |
| A08 | submit busy | — | confirmation replaces form | banner | identical for known/unknown addresses |
| A09 | — | — | — | — | not in app (approved deviation) |
| A10 | — | — | — | — | not in app (approved deviation) |
| B01 | submit busy | — | → B02 | field-level + minimums | free-text must not fail |
| B02 | submit busy | none selected | → B03 | continue disabled | exactly one choice |
| B03 | submit busy | — | → B04 | range + placeholder grade | no exam-date control |
| B04 | — | — | summary | — | read-only echo of answers |
| M14 | confirming | — | signed out | — | **dialog itself missing** |


## 13. Design state

| Kind | Item |
|---|---|
| **Approved updates (frame behind the app)** | A06 is an emailed **link**, not OTP (`85:27` must be redrawn) · `85:2` name is **required** (frame says optional) · `85:2` third password rule is **a symbol** · A05 has **no Apple sign-in** · A07 **Face ID deferred** · A09 reset is on the **hosted page** · A10 is **prototype-only** (Q13) · A01 tagline *"Turn any material into mastery."* |
| **Figma Update Required** | `85:27` (OTP + expiry countdown) and `85:2` (optional name, uppercase rule). Both change **no code**; T5 and T6 redraw them. |
| **Verified and now published** | **22 new dark PNGs + 37 specifications** staged by M04: B06/B07 (conflict-flagged) and the 20 state frames listed in §8.3. |
| **Corrected frame name** | The earlier revision named A09 `DARK_09_ForgotPassword_Reset_Saleh_202300540`; the verified frame name is `DARK_09_ForgotPassword_Confirm_Saleh_202300540` (`85:85`). The verified name is used here — a correction, not a lost requirement. |
| **Rejected** | D29 Exam Boost · D30 Study-to-Unlock — not to be reintroduced (doc 02, doc 17 §8). |
| **Unresolved — owner decisions** | D1 A01 splash dots · D2 A04 privacy wording · D3 A05 legal documents · D4 M14 copies control · D5 light-mode sign-off |
| **Unresolved — recorded conflicts** | C03 B06/B07 canonical status (doc 03 vs doc 17) · C09 screen codes are feature-scoped (A01/B01/B02/E01–E09 reused across features) · C07 doc 03 tags B02→F03 and B03→F06 while both are published in `f01/` |


## 14. Task register and traceability

**12 tasks · 42 parts · 5 decisions.** IDs are preserved verbatim from the M1 report §7.6 and this handover's original §13; the machine-readable twin is `f01-task-register.json`, and the screen-level view is `F01-TASK-SCREEN-MAP.md`.

### 14.1 Actionable now

| ID | Objective | Screens | Parts | Files | Acceptance |
|---|---|---|---|---|---|
| **T-F01-01** | Ship the M14 sign-out confirmation (the one confirmed F01 defect). | M14 | 4 | Features/Notifications/SettingsView.swift<br>Resources/en.lproj/Localizable.strings<br>Resources/ar.lproj/Localizable.strings | Tap → dialog; Cancel keeps the session; confirm ends the session once. |
| **T-F01-02** | Rule on D1 (A01 splash dots) and record it. | A01 | 3 | docs/handover/F01-AUTHENTICATION.md | Ruling recorded in writing. |
| **T-F01-03** | Verify the onboarding dots against 84:24 — verify, do not rebuild. | A02 · A03 · A04 | 4 | evidence only | All four hold, screenshot recorded. |
| **T-F01-04** | Record the A03 arrangement finding (dark horizontal vs light vertical). | A03 | 3 | docs/handover/F01-AUTHENTICATION.md | Note added; no second diagram. |
| **T-F01-05** | Verify the A06 link flow on device (real inbox round-trip). | A06 | 4 | evidence only | Pass/fail recorded with screenshots. |
| **T-F01-06** | Add a guard test proving sign-up sends no role and no plan. | A05 · A07 · A10 | 3 | ios/StudyForge/StudyForgeTests/AuthViewModelTests.swift | Test fails if a role field is introduced. |
| **T-F01-07** | Verify session restoration end to end. | A01 · A07 | 3 | evidence only | No log-in flash; one destination. |

### 14.2 Decision-blocked

| ID | Objective | Blocked by | Screens | Parts | Acceptance |
|---|---|---|---|---|---|
| **T-F01-B1** | Publish and wire the legal links on A05. | D3 | A05 | 4 | Two working links; Arabic wraps correctly. |
| **T-F01-B2** | Resolve the A04 privacy copy so one policy is stated and it matches the router. | D2 | A04 | 4 | Two visible claims can no longer contradict. |
| **T-F01-B3** | Ship or defer the M14 offline-copies control. | D4 | M14 | 3 | No control that pretends to work. |
| **T-F01-B4** | Re-point B04's destination at F07's dashboard when B05 lands. | F07 B05 | B01 · B02 · B03 · B04 | 4 | Button lands on the real dashboard. |
| **T-F01-B5** | Approve light-mode sign-off for F01, per screen. | D5 | A01 · A02 · A03 · A04 · A05 · A06 · A07 · A08 · A09 · A10 · B01 · B02 · B03 · B04 · M14 | 3 | Every screen has a stated light position. |

### 14.3 Legacy IDs (T1–T8) and their mapping

The original §13 tasks are **kept**, not replaced. Several duplicate a `T-F01-*` scope; two are Figma-only.

| Legacy | Screens | Equivalent | Note |
|---|---|---|---|
| **T1** | A02 · A03 · A04 | `T-F01-03` | same scope: verify the dots |
| **T2** | A03 | `T-F01-04` | same scope: record the diagram arrangement |
| **T3** | A05 | `T-F01-B1` | same scope: legal links (blocked by D3) |
| **T4** | M14 | `T-F01-01 + T-F01-B3` | dialog (01) plus the copies decision (B3) |
| **T5** | A06 | — | **Figma-only**: redraw dark 85:27 to the link flow. No T-F01 twin. |
| **T6** | A05 | — | **Figma-only**: drop "(optional)", third rule → "A symbol". No T-F01 twin. |
| **T7** | A01 | `T-F01-02` | same scope: rule on the splash dots (D1) |
| **T8** | 15 screens | `T-F01-B5` | same scope: light-frame sign-off (D5) |

### 14.4 Owner decisions

| ID | Topic | Owner | Blocks | Options |
|---|---|---|---|---|
| **D1** | A01 splash dot strip | M1 | `T-F01-02` · `T7` | Remove the dots from the frames, or keep them and add them to the app |
| **D2** | A04 privacy wording | M1 | `T-F01-B2` | One policy, "data" vs "material", with or without the cloud fallback |
| **D3** | A05 legal documents | M1 + institution | `T-F01-B1` · `T3` | When Terms and Privacy exist, and who publishes them |
| **D4** | M14 offline-copies control | M1 | `T-F01-B3` · `T4` | Dialog now and copies later, or both deferred behind the capability |
| **D5** | Light-mode sign-off scope | M1 | `T-F01-B5` · `T8` | Per-screen approval list for the archived light references |

**An agent may not resolve a decision.** It reports the question and waits — including when the answer looks obvious from the code.

## 15. Feature-level acceptance criteria

F01 is complete for demonstration only when **all** of the following hold, each with an artefact:

| # | Criterion | Evidence required |
|---|---|---|
| 1 | A new account reaches the signed-in home through sign-up → verification → wizard, with **no role step** | device walkthrough, both languages |
| 2 | No code path writes `role` or `plan`; the guard test exists and fails if one is introduced | `T-F01-06` test output |
| 3 | Sign-out asks first, Cancel keeps the session, confirm ends exactly one session (**M14**) | `T-F01-01` walkthrough |
| 4 | Abandoning the wizard mid-way resumes at the step left off and is not let through early | `ProfileGateTests` + walkthrough |
| 5 | Every screen's **pass** and **fail** scenario from §9/§10 has been demonstrated | screenshots per screen |
| 6 | VoiceOver walkthrough **and** AX5 Dynamic Type pass, reported separately | two recorded passes |
| 7 | Arabic RTL verified: mirrored layout, single-sentence legal text wraps, no truncation | screenshots |
| 8 | Dark **and** light checked for every implemented screen | screenshots |
| 9 | `check-strings` and `check-tokens` pass | command output |
| 10 | The build runs on the Simulator with the F01 test files green | pasted test output |

Criteria 1–3 are behaviour; 4–10 are evidence. **A criterion without an artefact is not met** — this project has already recorded two claims that a run later disproved.

## 16. Test scenarios — pass and fail, per screen

| Screen | Pass scenario (must demonstrate) | Fail scenario (must also demonstrate) |
|---|---|---|
| A01 | Launches, shows tile + tagline + indicator, resolves to exactly one destination. | Never resolves, flashes the wrong screen, or shows page dots that page nothing. |
| A02 | Three dots, active dot follows the page, Skip completes, button advances. | Swiping onto the last page completes onboarding; the dots disagree with the frame. |
| A03 | Four steps, correct order, legible at 390 pt and in Arabic. | Steps clipped, unreadable in Arabic, or a duplicate diagram added. |
| A04 | All three claims render, wrap and mirror; the screen states one privacy policy. | Two visible claims contradict each other, or the copy promises on-device processing the router does not guarantee. |
| A05 | Rules tick as typed; invalid submit shows inline errors; valid submit reaches A06; links open the documents once D3 lands. | Legal text that looks tappable and is not; errors only after submit with no field marking. |
| A06 | Re-check advances only when the server says verified; resend is rate-limited visibly; a wrong address can sign out. | The screen claims verified while the token is still unverified, or the countdown can be bypassed. |
| A07 | Wrong password shows one banner; correct credentials reach the right destination; editing clears the banner. | A credentials error attached to a field, or a double submit firing two requests. |
| A08 | Sends once, shows the same confirmation for any address, cannot be spammed. | Different wording reveals whether an account exists. |
| A09 | The deviation stays documented and A08 names the hosted page. | An in-app reset form is built to match the dark frame. |
| A10 | No path in the app writes `role`; `CustomClaims` stays read-only; demo roles come from the console. | A role card, a `role` write, or a client-side claim override appears anywhere. |
| B01 | A free-text institution and subjects save as typed; Continue enforces the minimums. | A typed institution is rejected because it is not in the catalogue. |
| B02 | Four cards, one choice, Continue advances, F03 receives the value. | A style is offered that F03 does not understand. |
| B03 | Values persist and F06 can read them once the planner lands. | The fields are captured in a shape F06 cannot consume, or an exam-date control appears. |
| B04 | The summary matches what the student entered at every step. | The summary re-derives defaults instead of echoing answers. |
| M14 | Tap → dialog; Cancel keeps the session and returns to Settings; confirm ends the session once. | A single tap signs out with no confirmation, or Cancel still signs out. |

**Fixtures and environment (verified names):**

| Need | How |
|---|---|
| Project / scheme | `ios/StudyForge/StudyForge.xcodeproj` · scheme `StudyForge` · test target `StudyForgeTests` |
| Deterministic auth | `MockAuthService(latency: .zero)` with `initialState:` and `forceFailure(.wrongCredentials / .networkUnavailable / .tooManyRequests / .emailAlreadyInUse)` |
| Open an onboarding page | `xcrun simctl launch <device> com.studyforge.app -onboardingPage 2` (DEBUG only) |
| Open the wizard directly | `xcrun simctl launch <device> com.studyforge.app -seedProfileSetup -profileSetupStep 2` (DEBUG only, compiled out of Release) |
| Demo roles | the DEBUG `key` toolbar button on A07 (`developerAccountSwitcher`) |
| Verification email | a real inbox — A06 cannot be faked end to end |
| First-run state | delete the app from the simulator, or `previewing(session: nil, hasCompletedOnboarding: false)` |


## 17. Unresolved decisions and implementation blockers

| Blocker | Scope | What it stops | Who |
|---|---|---|---|
| **D3** legal documents do not exist | A05 | `T-F01-B1` / `T3` — the links cannot be made real | M1 + institution |
| **D2** privacy wording | A04 | `T-F01-B2` — the copy cannot be approved while two claims contradict | M1 |
| **D1** splash dots | A01 | `T-F01-02` / `T7` — the frame and the app disagree | M1 |
| **D4** offline-copies control | M14 | `T-F01-B3` / `T4` (the dialog itself is **not** blocked) | M1 |
| **D5** light-mode sign-off | all 15 | `T-F01-B5` / `T8` — no screen has an approved light position | M1 |
| **F07 B05 does not exist** | B04 | `T-F01-B4` — the button lands on the signed-in home | M3 |
| **C03** B06/B07 canonical status | B06, B07 | Counting them as F01 screens; they are published as references only | M1 |
| **R22** in-app reset needs an associated domain + paid account | A09 | nothing — recorded so nobody builds it | external |
| **F03 contract unconfirmed** | B02 | `R7` — the stored enum must match M2's prompt builder | M2 |
| **No runtime evidence** | all | every "Implemented" claim in this file | M1 + M3 |

Nothing in this list is "almost done". Each one is a decision or a dependency, not a defect to fix quietly.

## 18. Native SwiftUI guidance (do not translate the frame)

The frames are 390 × 844 with **Inter**; the app is SwiftUI with **SF Pro**, Dynamic Type to AX5 and full Arabic mirroring. Copying Figma coordinates or typing literal sizes/colours produces a screen that fails accessibility review on the first pass.

| Do | Do not |
|---|---|
| Compose with `VStack`/`HStack`/`Grid` and `Spacing`/`Layout` tokens | Place views with `.offset`/`position` at Figma x/y |
| Use `TypeScale` styles so AX5 scales every label | Hard-code 34/28/17 pt or set `.font(.system(size:))` |
| Use `ColorTokens` semantic names (and the `…Text` variants when the hue is text) | Use hex literals or the fill hue as a label colour |
| Use leading/trailing and let Arabic mirror | Use `.left`/`.right`, or manually flip for RTL |
| Use SF Symbols already in the component set | Drop in a Figma SVG (no vector was added; the glyphs are SF Symbols) |
| Let `SFErrorBanner`/`SFErrorView` own failure text from `AppError` | Write bespoke error copy in a view |
| Keep one screen per view file, DI through `AppContainer` | Construct a service inside a view, or add a singleton |
| Keep the single `AttributedString` legal sentence | Split it into HStacks to position the links |
| Use `.isHeader` on headings and combine cards into one element | Leave three separate labels for one claim |
| Respect Reduce Motion where anything animates | Add a decorative animation to the splash |

**The frame is a relationship map:** what is emphasised, what is grouped, what comes first. When the frame and a token disagree, the token wins and the frame is listed in §13.

## 19. Existing work to reuse — do not rebuild

| Already exists | Reuse for |
|---|---|
| `SFPageDots` | A02–A04 footer indicator (the `TabView` indicator is deliberately hidden) |
| `SFPipelineDiagram` | A03 four-step loop |
| `SFPasswordStrengthMeter` + `Core/Auth/PasswordStrength` | A05 live rules and strength |
| `SFErrorBanner` + `AppError` | A05/A06/A07 failures, already localised |
| `SFSegmentedField`, `SFChoiceChip`, `SFChipFlow` | B01 year + subjects |
| `SFRadioCard` | B02 four style cards |
| `SFSlider` | B03 weekly hours |
| `SFDetailRow` | A06 address row, B04 summary rows |
| `MockAuthService` + `AppContainer` injection | tests, previews, demo accounts |
| `confirmationDialog` (SwiftUI) | M14 — **no new component** |

**Before proposing any new component, quote the file and line proving none covers the case.** F01 already ships the two components most often re-invented here (`SFPageDots`, `SFPipelineDiagram`); that misreading has already produced two false "missing" findings in this project.

## 20. Cline implementation instructions

Written for an agent handed this file plus doc 19. It implements **F01 only**.

**Non-negotiables before any code:** do not add a role step · do not build OTP · do not build Face ID · do not build an in-app reset · do not create `Features/F01/` · do not move or rename Swift files · do not resolve D1–D5 · do not claim a screen passes without a recorded run.

| Step | Instruction |
|---|---|
| 1 | **Read the authorities in order:** doc 19 §1–§5 + §13 → this file §0–§8 → the §9/§10 block for each screen you touch → §11–§17 → the may-change table in §21. |
| 2 | **Verify the ground:** `git rev-parse --show-toplevel`, `git branch --show-current` (never `develop`/`main`), `git status --short`, `git log --oneline -5`, and that `Features/{Auth,Onboarding,ProfileSetup}` exist. |
| 3 | **Read the code you intend to change, in full.** Do not conclude something is missing because a grep was empty — search `DesignSystem/Components` and `Core/` first, and quote the evidence. |
| 4 | **Compare each screen with its dark and light export** and read its status label. Dark first; light is in scope. |
| 5 | **Name the exact change and files:** screen ID, node ID, files, what changes, what does **not**. Say explicitly when a screen needs no code change — most F01 screens do not. |
| 6 | **Reuse before you build.** F01's components and services already exist (§19); a new component needs a file+line proof that nothing covers the case. |
| 7 | **Follow the architecture:** one screen per view file, DI through `AppContainer`, tokens and components in `DesignSystem`. Relocation is a separate approved migration (doc 19 §13). |
| 8 | **Implement approved requirements only.** Everything *Pending Owner Decision*, *outdated* or *archived* stays out of the diff — report the decision and wait. |
| 9 | **Verify like a reviewer:** fidelity, navigation in and out, every documented state, dark + light, Arabic RTL, then **two separate accessibility passes** — VoiceOver, and AX5 Dynamic Type. One does not evidence the other. |
| 10 | **Run it and quote it:** build for the Simulator, run the F01 test files, paste the real output. No test covers `SplashView`, `OnboardingView` rendering, `SFPageDots` or M14 — those need screenshots and a walkthrough. |
| 11 | **Report, then stop:** per-screen existing/changed/deferred table, exact `git diff` per file, command output, screenshots, one-file-per-commit plan with scope `F01` (`docs/12` §5.1). **Get explicit approval before committing or pushing.** |

### 20.1 Stop conditions — halt and ask, do not guess

| Situation | Stop because |
|---|---|
| A change would resolve D1–D5 | Only M1 decides |
| A screen seems to need a new shared component | F01 requires none (§7); the proposal is a misreading until proven |
| A file move or `project.pbxproj` edit is implied | Relocation is a separate approved migration needing macOS |
| More than one feature is in the diff | One agent, one feature — repository-wide edit access is a permission, not a lane |
| The fix would change a stored value's shape (B02/B03) | That is a cross-feature contract change with F03/F06 |
| M14 seems to need `AuthService` changes | The dialog is presentation; the service already signs out |
| A test would have to be weakened to pass | Escalate — never weaken an assertion |
| The work needs another member's feature folder | Out of lane, even with edit access |


### 20.2 Ready-to-copy starter prompt

Paste this with the repository open. Nothing in it needs editing.

```text
You are implementing F01 (Authentication & Role-Based Onboarding) in the StudyForge iOS app.
Feature owner: M1 Saleh; primary tester: M3. You implement F01 only.

READ FIRST, in this order — do not skip and do not skim:
1. docs/19-FEATURE-MVVM-HANDOVER.md — the mandatory Feature-Based MVVM standard: §1–§5, §11, §13.
2. docs/handover/F01-AUTHENTICATION.md — this specification. Read §0–§8, then the §9/§10 block for each
   screen you touch, then §11–§17, §20.1 (stop conditions) and §21 (what may change).
3. docs/design/DESIGN-MANIFEST.json — the machine index: feature F01, each screen id, node id, deep link,
   PNG and specification path, approval status and conflicts.
4. docs/03-SCREEN-INVENTORY.md rows A01–A10, B01–B04, M14, and docs/design/f01/ (dark + light references).

THEN, BEFORE WRITING CODE:
- Verify the repo: git rev-parse --abbrev-ref HEAD must NOT be develop or main; git status must be clean
  apart from known untracked files. Report the branch and HEAD to me.
- Read the current implementation of every screen you intend to change, in full. Do not conclude that
  something is missing because a grep found nothing — search DesignSystem/Components and Core/ first, and
  if you propose a new component, quote the file and line proving none covers the case. F01 already ships
  SFPageDots and SFPipelineDiagram.
- Produce a table: screen | exists | required change | deferred-and-why | files to change.
- Wait for my approval of that table. Do not implement before approval.

RULES:
- Feature-Based MVVM: Views/ViewModels/Services/Models per feature; shared services stay in Core; tokens
  and components stay in DesignSystem; DI through AppContainer; no singletons, no Features/F01 folder.
  Do NOT move or rename existing Swift files — relocation is a separate, separately approved migration.
- Implement only approved requirements. Do not resolve any Pending Owner Decision yourself: D1 splash dots,
  D2 privacy wording, D3 legal documents, D4 M14 offline-copies control, D5 light-mode sign-off.
- Never: add a role picker or write role; build OTP to match an outdated frame; add Face ID; add an in-app
  password reset; add exam-date pickers; copy the light splash's 72 pt tile or shadow; remove the existing
  onboarding dots or diagram.
- Localisation: every string via L10n, both catalogues, no literals. Design tokens only, no literal
  colours, sizes, paddings or radii.

VERIFY BEFORE REPORTING:
- Build for the Simulator; run the F01 test files named in §7.3 and paste the real output.
- Screenshot each changed screen in Dark and Light, in English and Arabic.
- Walk VoiceOver and state what each element reads; then separately set Dynamic Type to AX5 and confirm
  nothing clips, truncates or overlaps. Report both passes, or say which you could not run.
- Demonstrate the pass scenario AND the fail scenario from the screen's block.
- If you cannot run something, say "not run" — never imply a pass.

DELIVER: per-screen existing/changed/deferred table, exact git diff per file, command output, screenshots,
and a one-file-per-commit plan with scope F01. Then STOP for my approval before committing.
Do not push, do not open a PR.
```

## 21. What may change on each F01 screen

"Verify only" means the implementation exists and the work is a recorded check, not a build.

| Screen | Exists in source | May change | Must not |
|---|---|---|---|
| **A01** | `SplashView.swift` — tile, wordmark, tagline, indicator | nothing unless a verification defect is found | add page dots (D1 open); copy the light frame's 72 pt tile, shadow or gradient |
| **A02–A04** | `OnboardingView` + VM, `SFPageDots` (~line 162), `SFPipelineDiagram` (~line 117) | **A04 copy only after D2** | rebuild the dots or the diagram; remove `indexDisplayMode: .never` |
| **A03** | `SFPipelineDiagram(steps: PipelineStep.all)` | nothing until the appearance question is answered | build a second diagram; "fix" the vertical rail (light `1:87` is vertical) |
| **A05** | `SignUpView` + VM; live rules; legal sentence | replace the inert sentence with real links **once D3 provides the documents** | add Apple sign-in; rename the rule to "uppercase"; split the sentence into HStacks |
| **A06** | `EmailVerificationView` + VM; countdown, re-check, sign-out | nothing but defects | build OTP; trust a client-side "verified" flag |
| **A07** | `LoginView` + VM; banner | nothing but defects | add Face ID |
| **A08** | `ForgotPasswordView` + VM; identical confirmation | nothing but defects | reveal whether an address exists; change the hosted-reset guidance |
| **A09** | **absent by decision** | nothing | implement an in-app reset form |
| **A10** | **absent by decision** | nothing | add role cards, or any code that writes `role` |
| **B01–B04** | `ProfileSetup*View` + VMs, `ProfileSetupFlowModel`, `ProfileSetupAnswers` | defects only; B04's destination changes **only when F07 delivers B05** | add exam-date pickers (Q11); add a rendered learning-style preview; re-point B04 early |
| **M14** | **dialog missing; sign-out works** — `SettingsView.swift` signs out immediately | **add the confirmation dialog**; the copies control only when D4 says so | break the working sign-out; invent a frame ID; ship a control with nothing behind it |

**Cross-feature interfaces (intended, not verified):** B02's style → F03 (M2) · B03's answers → F06 (M3) · B04's destination → F07 `B05` (M3) · M14 hosted in F14's `SettingsView`. Each is an interface to agree with the owning member; changing the *shape* of a stored value is a cross-feature change to report, not to make.

## 22. What changed in this revision

| Change | Why |
|---|---|
| Every screen now carries its **verified** frame name, node id, deep link, 2× export size, sha256 and specification path | M01–M03 verified all 252 frames independently; the previous revision carried ids without hashes or specs |
| **20 state frames** published and indexed against their base screen | they existed in the Figma file and were invisible to the repository |
| B06/B07 added as **conflict-flagged references**, not canonical screens | C03: doc 03 and doc 17 disagree; the conflict is recorded rather than silently chosen |
| Task register consolidated — **12 tasks / 42 parts / 8 legacy ids / 5 decisions** | task ids lived in two documents and the mapping between them was implicit |
| Added the **state matrix**, **feature-level acceptance criteria** and a **fixtures table** | doc 19 §11 and §15 require them; the previous file had them only per screen |
| Added explicit **stop conditions** for an implementing agent | the old protocol said what to build, not when to halt |
| Added **SwiftUI guidance** ("do not translate the frame") | the frames are Inter at 390 × 844; copying coordinates breaks AX5 and RTL |
| Preserved: all 15 screen blocks, T1–T8, D1–D5, the 20-file test inventory, the light-frame analysis, the Cline protocol | the existing file is real work being extended, not replaced |

**Unchanged by this revision:** ownership, tester assignment, historical authorship, every requirement, every decision, every Swift file, and the D29/D30 rejection.

## 23. Evidence gaps — stated, not implied

1. **No runtime evidence exists for any F01 screen** — no device pass, no simulator pass, no screenshot set. Every "Implemented" line is source reading.
2. **Verification is unproven end to end** — A06 depends on a real inbox round-trip that has not been recorded.
3. **Prototype wiring was not exercised** — reactions are counted from the file (M02), not clicked through.
4. **No test covers the views**, so a green suite says nothing about the screens in §9–§10.
5. **B06/B07 canonical status is unresolved** (C03); this file does not settle it.
6. **The F03/F06 contracts are intended, not confirmed** — B03's answers are stored and nothing reads them yet.

**If an agent proposes any of these, reject it and point it back at this file:**

- a new `PageIndicator` component (A02's `SFPageDots` exists)
- a new diagram view (A03's `SFPipelineDiagram` exists)
- key renames in `Localizable.strings`
- a `Features/Auth/Services/` folder (no unique service exists)
- any diff that resolves D1–D5 without your written decision
- a Swift change justified only by a frame detail listed as *Figma Update Required*
- an in-app password reset, a role picker, OTP boxes, Face ID or Apple sign-in

**Nothing in this handover is a `Verified Pass`, and none of it is claimed as one.**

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
4. **Existing implementation and history.** **47 files indexed** · **0** self-declared `TODO`/`FIXME` markers · **47 `NOT ANALYSED`**. The `REUSE`/`COMPLETE` classes this line previously carried were **retracted** by revision 2 of `docs/SWIFT-FILE-MAPPING.md`: a file is never classified from the absence of a marker, and `NOT ANALYSED` records that the requirement-by-requirement comparison has **not** been executed — it is **not** a completeness claim. Tests in `ios/StudyForge/StudyForgeTests`: 92 files (shared).
   Historical authorship and commit history are untouched by this reconciliation.
5. **Previous versus updated Figma.** 37 references are live-verified for this
   feature (0 production, 0 sample, 0 test-only, 37 unclassified legacy). Amendment
   `SUPPLEMENTARY-27` in `DESIGN-MANIFEST.json` records the 27 frames added on this date; nothing was removed.
6. **Screens, node ids and direct links.** Every row below resolves on disk; the Figma link is
   `https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=<node with `-` for `:`>`.

| Screen | Node | Class | Approval | PNG | Spec |
|---|---|---|---|---|---|
| `—` | `1499:250` | variant / unclassified | PENDING_REVIEW | `10d-role-select-code-cleared-dark-1499-250.png` | `DARK-10d-RoleSelect-CodeCleared__1499-250.json` |
| `—` | `1499:309` | variant / unclassified | PENDING_REVIEW | `10b-role-select-tutor-dark-1499-309.png` | `DARK-10b-RoleSelect-Tutor__1499-309.json` |
| `—` | `1499:368` | variant / unclassified | PENDING_REVIEW | `10c-role-select-admin-dark-1499-368.png` | `DARK-10c-RoleSelect-Admin__1499-368.json` |
| `—` | `1505:46` | variant / unclassified | PENDING_REVIEW | `10e-tutor-setup-dark-1505-46.png` | `DARK-10e-Tutor-Setup-Saleh-202300540__1505-46.json` |
| `—` | `1505:88` | variant / unclassified | PENDING_REVIEW | `10f-admin-setup-dark-1505-88.png` | `DARK-10f-Admin-Setup-Saleh-202300540__1505-88.json` |
| `—` | `1578:313` | variant / unclassified | PENDING_REVIEW | `11c-profile-setup-academic-year2-dark-1578-313.png` | `DARK-11c-ProfileSetup-Academic-Year2-Saleh-202300540__1578-313.json` |
| `—` | `1578:372` | variant / unclassified | PENDING_REVIEW | `11d-profile-setup-academic-year3-dark-1578-372.png` | `DARK-11d-ProfileSetup-Academic-Year3-Saleh-202300540__1578-372.json` |
| `—` | `1578:431` | variant / unclassified | PENDING_REVIEW | `11e-profile-setup-academic-year4-dark-1578-431.png` | `DARK-11e-ProfileSetup-Academic-Year4-Saleh-202300540__1578-431.json` |
| `—` | `1663:397` | variant / unclassified | PENDING_REVIEW | `11j-add-course-year1-focused-dark-1663-397.png` | `DARK-11j-AddCourse-Year1-Focused-Saleh-202300540__1663-397.json` |
| `—` | `1663:417` | variant / unclassified | PENDING_REVIEW | `11k-add-course-year2-focused-dark-1663-417.png` | `DARK-11k-AddCourse-Year2-Focused-Saleh-202300540__1663-417.json` |
| `—` | `1663:437` | variant / unclassified | PENDING_REVIEW | `11l-add-course-year3-focused-dark-1663-437.png` | `DARK-11l-AddCourse-Year3-Focused-Saleh-202300540__1663-437.json` |
| `—` | `1663:457` | variant / unclassified | PENDING_REVIEW | `11m-add-course-year4-focused-dark-1663-457.png` | `DARK-11m-AddCourse-Year4-Focused-Saleh-202300540__1663-457.json` |
| `—` | `1673:207` | variant / unclassified | PENDING_REVIEW | `11n-add-course-year1-empty-dark-1673-207.png` | `DARK-11n-AddCourse-Year1-Empty-Saleh-202300540__1673-207.json` |
| `—` | `1673:222` | variant / unclassified | PENDING_REVIEW | `11o-add-course-year2-empty-dark-1673-222.png` | `DARK-11o-AddCourse-Year2-Empty-Saleh-202300540__1673-222.json` |
| `—` | `1673:237` | variant / unclassified | PENDING_REVIEW | `11p-add-course-year3-empty-dark-1673-237.png` | `DARK-11p-AddCourse-Year3-Empty-Saleh-202300540__1673-237.json` |
| `—` | `1673:252` | variant / unclassified | PENDING_REVIEW | `11q-add-course-year4-empty-dark-1673-252.png` | `DARK-11q-AddCourse-Year4-Empty-Saleh-202300540__1673-252.json` |
| `—` | `1732:128` | variant / unclassified | PENDING_REVIEW | `13b-study-goals-state8h-dark-1732-128.png` | `DARK-13b-StudyGoals-State8h-Saleh-202300540__1732-128.json` |
| `—` | `1732:216` | variant / unclassified | PENDING_REVIEW | `13c-study-goals-state20h-dark-1732-216.png` | `DARK-13c-StudyGoals-State20h-Saleh-202300540__1732-216.json` |
| `—` | `1753:198` | variant / unclassified | PENDING_REVIEW | `14b-profile-setup-complete-375x667-dark-1753-198.png` | `DARK-14b-ProfileSetup-Complete-375x667-Saleh-202300540__1753-198.json` |
| `—` | `1753:254` | variant / unclassified | PENDING_REVIEW | `14c-profile-setup-complete-rtl-dark-1753-254.png` | `DARK-14c-ProfileSetup-Complete-RTL-Saleh-202300540__1753-254.json` |
| `A01` | `84:13` | canonical / unclassified | PENDING_REVIEW | `A01-splash-dark-84-13.png` | `DARK-01-Splash-Logo-Saleh-202300540__84-13.json` |
| `A02` | `84:24` | canonical / unclassified | PENDING_REVIEW | `A02-onboarding-value-prop-dark-84-24.png` | `DARK-02-Onboarding-ValueProp-Saleh-202300540__84-24.json` |
| `A03` | `84:42` | canonical / unclassified | PENDING_REVIEW | `A03-onboarding-how-it-works-dark-84-42.png` | `DARK-03-Onboarding-HowItWorks-Saleh-202300540__84-42.json` |
| `A04` | `84:69` | canonical / unclassified | PENDING_REVIEW | `A04-onboarding-ai-privacy-dark-84-69.png` | `DARK-04-Onboarding-AIPrivacy-Saleh-202300540__84-69.json` |
| `A05` | `85:2` | canonical / unclassified | PENDING_REVIEW | `A05-signup-email-dark-85-2.png` | `DARK-05-SignUp-Email-Saleh-202300540__85-2.json` |
| `A06` | `85:27` | canonical / unclassified | PENDING_REVIEW | `A06-verify-email-dark-85-27.png` | `DARK-06-SignUp-OTP-Verify-Saleh-202300540__85-27.json` |
| `A07` | `85:44` | canonical / unclassified | PENDING_REVIEW | `A07-login-dark-85-44.png` | `DARK-07-Login-Saleh-202300540__85-44.json` |
| `A08` | `85:67` | canonical / unclassified | PENDING_REVIEW | `A08-forgot-password-request-dark-85-67.png` | `DARK-08-ForgotPassword-Request-Saleh-202300540__85-67.json` |
| `A09` | `85:85` | canonical / unclassified | PENDING_REVIEW | `A09-forgot-password-confirm-dark-85-85.png` | `DARK-09-ForgotPassword-Confirm-Saleh-202300540__85-85.json` |
| `A10` | `85:99` | canonical / unclassified | PENDING_REVIEW | `A10-role-select-dark-85-99.png` | `DARK-10-RoleSelect-Saleh-202300540__85-99.json` |
| `B01` | `85:123` | canonical / unclassified | PENDING_REVIEW | `B01-profile-setup-academic-dark-85-123.png` | `DARK-11-ProfileSetup-Academic-Saleh-202300540__85-123.json` |
| `B02` | `85:157` | canonical / unclassified | PENDING_REVIEW | `B02-profile-setup-learning-style-dark-85-157.png` | `DARK-12-ProfileSetup-LearningStyle-Saleh-202300540__85-157.json` |
| `B03` | `85:185` | canonical / unclassified | PENDING_REVIEW | `B03-profile-setup-study-goals-dark-85-185.png` | `DARK-13-ProfileSetup-StudyGoals-Saleh-202300540__85-185.json` |
| `B04` | `85:214` | canonical / unclassified | PENDING_REVIEW | `B04-profile-setup-complete-dark-85-214.png` | `DARK-14-ProfileSetup-Complete-Saleh-202300540__85-214.json` |
| `B06` | `85:285` | canonical / unclassified | PENDING_REVIEW | `B06-profile-view-dark-85-285.png` | `DARK-16-Profile-View-Saleh-202300540__85-285.json` |
| `B07` | `85:339` | canonical / unclassified | PENDING_REVIEW | `B07-profile-edit-dark-85-339.png` | `DARK-17-Profile-Edit-Saleh-202300540__85-339.json` |
| `M14` | `85:2527` | canonical / unclassified | PENDING_REVIEW | `M14-logout-confirm-dark-85-2527.png` | `DARK-141-Logout-Confirm-Saleh-202300540__85-2527.json` |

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

    Unfinished today: `AuthService.swift`, `CourseCatalogueStore.swift`, `TargetGrade.swift`, `ForgotPasswordView.swift`, `LoginView.swift`, `SignUpView.swift`, `OnboardingPage.swift`, `ProfileSetupAcademicView.swift`.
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

Reconciled against [`docs/IMPLEMENTATION-READINESS-2026-11-29.md`](../IMPLEMENTATION-READINESS-2026-11-29.md). For **F01**: **37** reference entries (**17** canonical, **0** design-only), **37** still `PENDING_REVIEW`, **7** flagged by a manifest conflict, **47** rows in the per-feature index of `docs/SWIFT-FILE-MAPPING.md`, and **0** item(s) in the ten-item evidence-backed queue.

**Status: documentation and design evidence reconciled — no runtime claim.** **No** self-declared marker exists in F01's indexed files, and that is **not** evidence of completeness — it means the requirement comparison is still owed. Owner and pending decisions are in the readiness document §1 and §4.


## 24. Implementation register — requirement-level audit (2026-11-30)

**Unit = one register task from §14.** Statuses are **mutually exclusive**: `IMPLEMENTED-VERIFIED` (code read *and* a
named executed check) · `IMPLEMENTED-UNVERIFIED` (code read, no run) · `PARTIAL` (some behaviour present, named
behaviour absent) · `MISSING` · `BLOCKED-DECISION` · `BLOCKED-DEPENDENCY` · `DOC-ONLY` (documentation/evidence only).
**Runtime is `NOT RUN` for every row** — no simulator, device or test was executed in this pass, so no row is
`IMPLEMENTED-VERIFIED`. Original requirements: `docs/02` §4 F01 row and §6 F01 steps. No `U1–U10` decision blocks any
F01 row.

### `T-F01-01` — ship the M14 sign-out confirmation · **PARTIAL**
- **Objective:** tapping *Sign out* asks first; Cancel keeps the session; confirm ends it once.
- **Current requirement:** `docs/02` §6 F01 / M14; frame `DARK_141_Logout_Confirm` `85:2527`.
- **Existing code:** `Features/Notifications/SettingsView.swift:31` (`@State isSigningOut`), `:88` (the row calls
  `signOut()`), `:107–111` (`isSigningOut = true; defer { false }; try? await container.auth.signOut()`).
- **Existing behaviour:** the control exists and ends the session; **there is no `confirmationDialog` anywhere in the
  file** (`grep -n 'confirmationDialog' SettingsView.swift` → 0 rows), so the M14 confirmation state is absent.
- **Preserve:** `isSigningOut` and the disabled-during-work guard (`:98`). **Modify:** wrap the action in a
  `.confirmationDialog` (destructive *Sign out* + `.cancel`); **replace `try?`** so a failed sign-out surfaces an
  `AppError` instead of silently returning.
- **Rules:** `TRACE-05` (states), `FC-17` (pass/fail). **Design:** M14 `85:2527`, `PENDING_REVIEW`.
- **Acceptance:** tap shows the dialog; Cancel leaves `AuthState.signedIn`; confirm signs out exactly once; a failing
  sign-out shows a banner and keeps the session. **Pass:** all four. **Fail:** immediate sign-out, double sign-out, or a
  silent failure. **Tests:** none exist; add `SettingsSignOutTests` over `MockAuthService` that throws.
- **DoD:** builds; four assertions demonstrated; EN+AR copy via `L10n`; one file per commit.

### `T-F01-06` — guard test proving sign-up sends no role and no plan · **PARTIAL**
- **Requirement:** `role` is server-owned; the rules accept only `student` on create (`docs/02` §4; `docs/09` Q13 —
  A10 is a recorded deviation).
- **Existing code:** `Features/Auth/SignUpViewModel.swift` — **no `role` and no `plan` property** (the word appears only
  in a comment); `AuthInput.minimumPasswordLength` is the authoritative password rule and `PasswordStrength` reads it
  rather than restating it.
- **Missing:** the **guard test**. `StudyForgeTests/AuthViewModelTests.swift` exists; whether it asserts the absence of
  a role field is **unverified** — read it before adding a duplicate.
- **Acceptance:** the test fails if a role/plan input is introduced. **Pass:** adding a `role` field breaks the suite.
  **Fail:** the test still passes with such a field present.

### `T-F01-07` — session restoration with no sign-in flash · **IMPLEMENTED-UNVERIFIED**
- **Requirement:** a restored session must not flash the login screen (`docs/02` §6 F01 step 1).
- **Existing code:** `Core/Auth/AuthService.swift` — `enum AuthState { unknown, signedOut, signedIn }` with
  `var isResolved: Bool { self != .unknown }`; the header states that treating "not yet answered" as "signed out"
  *"is what causes the classic sign-in flash on launch"*. `AuthStateBroadcaster` propagates changes.
- **Therefore:** the **mechanism** is present and deliberately modelled. Not established: whether `App/RootView.swift`
  gates on `isResolved`. **Verify `RootView` before changing anything**; do not add a second state machine.
- **Acceptance:** cold start restores without a flash; background→foreground keeps the session; sign-out clears
  `session` **and** `profileStatus`. **Tests:** `AuthServiceTests` and `ProfileGateTests` exist; neither covers launch.

### Documentation-only units
`T-F01-02` (rule on D1 splash dots — `BLOCKED-DECISION`) · `T-F01-04` (record the A03 dark-horizontal/light-vertical
arrangement — `DOC-ONLY`) · `T-F01-03`, `T-F01-05` (verify dots and the A06 inbox round-trip — `DOC-ONLY`, evidence
only) · `T-F01-B1` legal links (`BLOCKED-DECISION` D3; the links are inert) · `T-F01-B2` A04 copy
(`BLOCKED-DECISION` D2) · `T-F01-B3` M14 offline-copies control (`BLOCKED-DECISION` D4) · `T-F01-B4` re-point B04 at
F07's dashboard (`BLOCKED-DEPENDENCY`: F07 B05) · `T-F01-B5` light sign-off (`BLOCKED-DECISION` D5).

**Indexed but `NOT ANALYSED` (47 files):** `Features/ProfileSetup/*` (7), `Features/Onboarding/*` (4),
`Core/Profile/*` (13), and the remaining `Features/Auth/*`. Their requirement comparison is the owner's first task,
not a completeness claim.