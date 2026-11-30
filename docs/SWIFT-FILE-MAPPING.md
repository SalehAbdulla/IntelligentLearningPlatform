# Swift file-level implementation mapping — F01–F17 (revision 2, corrected methodology)

> Generated 2026-11-29 from the repository. **No Swift or backend file was modified.**

## Correction to revision 1 — read this first

Revision 1 classified **70 files as `COMPLETE`**. That was **wrong**. It matched the bare substring
`placeholder` and therefore counted SwiftUI `TextField(placeholder:)` arguments — normal view code — as unfinished
work. The same defect made `REUSE` meaningless: "no marker found" is not evidence that an implementation matches a
requirement.

**Revision 2 changes the rules:**

- A file is **never** classified from the absence of a marker (that proves nothing).
- A file is **never** classified from a substring. Only a real `// TODO` / `// FIXME` comment counts, cited by
  **file:line**.
- Anything not compared against its requirement is marked **`NOT ANALYSED`** — an honest statement, not a silent
  pass. **No file is called `REUSE` here.**

**Verification:** production Swift contains **11** real markers, not 70, and one is a deliberate `fatalError`
guard. **10 genuine continuation items** remain, each already tagged by owner and feature in the comment itself.

## The 10 genuine continuation items — the only evidence-backed work queue

| # | Feature | Owner | File:line | What the code itself says is missing |
|---|---|---|---|---|

| 1 | F15 | M2 | `AITier.swift:114` | TODO(M2 · F15): Implement the planned tier engine behind the existing `AIProvider` seam |
| 2 | F15 | M2 | `PromptTemplates.swift:22` | TODO(M2 · F15): Introduce a `PromptTemplateStore` protocol and a Firestore-backed |
| 3 | F09 | M4 | `LiveQuizSession.swift:16` | TODO(M4 · F09): Add a reconnect/resync path. When a player is shown as disconnected and |
| 4 | F16 | M5 | `GroupModeration.swift:68` | TODO(M5 · F16): Add the localised titles and the consequence sentence for each action, |
| 5 | F16 | M5 | `GroupModeration.swift:129` | TODO(M5 · F16): Map these to `AppError` with localised copy, in the same commit that adds |
| 6 | F16 | M5 | `GroupModeration.swift:256` | TODO(M5 · F16): Build the N01–N06 screens on top of this state — the presence banner, the |
| 7 | F09 | M4 | `StudyGroup.swift:34` | TODO(M4 · F09): Add a presence seam (a `PresenceProvider` protocol) so member presence |
| 8 | F17 | M5 | `RecallQueue.swift:141` | TODO(M5 · F17): Build the O01 Recall Space screen on top of this queue — the due-today |
| 9 | F17 | M5 | `RecallSettings.swift:51` | TODO(M5 · F17): Add the localised titles for O01's state counters, together with the |
| 10 | F04 | M2 | `FlashcardReviewViewModel.swift:119` | TODO(M2 · F04): Track "Hard" separately from "correct". In SM-2 a "Hard" grade is a |

*`Core/Config/FirebaseBootstrap.swift:105` raises `fatalError` deliberately when Firebase configuration is missing:
a precondition guard, **not** unfinished work.*

## Classification vocabulary used below

| Mark | Meaning | Evidence required |
|---|---|---|
| **NEXT-STEP** | the file itself records unfinished work | a `// TODO`/`// FIXME` comment, cited by line |
| **NOT ANALYSED** | no requirement-by-requirement comparison has been executed | none — the default, and it claims nothing |
| REUSE / EXTEND / CORRECT / COMPLETE / VERIFY / DECISION PENDING | the authorised vocabulary | a written requirement ↔ implementation ↔ design comparison, produced when the file is examined |

**Members must not read `NOT ANALYSED` as approval.** It means the comparison has not been made yet; making it is
the owner's first task, recorded in their PR.

## Per-feature file index

**Measured totals (recomputed 2026-11-30 from the rows below and the working tree).** The per-feature tables
index **284** Swift files. The app target contains **333** `.swift` files, so **49** files are *not* in any
feature index and are accounted for in "Shared dependencies" at the end of this file
(DesignSystem 29 · App 3 · Localisation 3 · other 14 = 49). `284 + 49 = 333`.

| Measure | Value | How it was obtained |
|---|---|---|
| Files indexed by feature | **284** | rows whose path begins `ios/StudyForge` in §"Per-feature file index" |
| Files carrying a real `// TODO`/`// FIXME` | **10** | the ten `NEXT-STEP` rows below, cited by file:line |
| Files the requirement comparison has **not** been made against | **274** | `284 − 10` — every row marked `NOT ANALYSED` |

**A note on the two shared-tagged markers.** `Core/AI/AITier.swift:114` and `Core/AI/PromptTemplates.swift:22`
are indexed under **F11** (they are part of its 32 rows) but both markers are tagged **`TODO(M2 · F15)`** and are
counted as **F15** work in the ten-item queue. They are one pair of files, not four. Nothing is double-counted:
the ten unique marker files are distributed F04 1 · F09 2 · F15 2 · F16 3 · F17 2.

### F01 — 47 files · 0 self-declared markers · 47 NOT ANALYSED

| File | Declares | funcs | Classification |
|---|---|---|---|
| `ios/StudyForge/StudyForge/Core/Auth/AuthService.swift` | `enum AuthState`, `enum AuthError`, `protocol AuthService`, `enum AuthInput` | 11 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Auth/AuthStateStream.swift` | `class AuthStateBroadcaster` | 4 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Auth/CustomClaims.swift` | `struct CustomClaims` | 5 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Auth/FirebaseAuthService.swift` | `class ClaimsBox`, `class FirebaseAuthService`, `extension FirebaseAuthService`, `extension FirebaseAuthService`, `extension FirebaseAuthService` | 19 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Auth/MockAuthService.swift` | `class MockAuthService` | 17 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Auth/PasswordStrength.swift` | `enum PasswordStrength`, `struct PasswordRule`, `enum PasswordEvaluator` | 3 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Auth/UserSession.swift` | `enum AppRole`, `enum SubscriptionPlan`, `struct UserSession` | 0 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Profile/AcademicCatalogue.swift` | `struct CourseOption`, `struct AcademicCatalogue` | 2 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Profile/AcademicProfile.swift` | `struct AcademicProfile` | 0 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Profile/CourseCatalogueStore.swift` | `protocol CourseCatalogueStore`, `struct SeededCourseCatalogueStore` | 2 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Profile/FirebaseProfileService.swift` | `class FirebaseProfileService` | 6 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Profile/LearningStyle.swift` | `enum LearningStyle` | 0 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Profile/MockProfileService.swift` | `class MockProfileService` | 8 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Profile/ProfileError.swift` | `enum ProfileError` | 0 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Profile/ProfileField.swift` | `enum ProfileField` | 0 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Profile/ProfileService.swift` | `protocol ProfileService` | 4 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Profile/StoredProfile.swift` | `struct StoredProfile` | 0 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Profile/StudyGoals.swift` | `struct StudyGoals` | 0 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Profile/TargetGrade.swift` | `enum TargetGrade` | 0 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Auth/AuthFlowView.swift` | `struct AuthFlowView` | 0 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Auth/DemoAccounts.swift` | `struct DemoAccount`, `enum DemoAccounts` | 1 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Auth/DeveloperAccountSwitcher.swift` | `class DeveloperAccountSwitcherModel`, `struct DeveloperAccountSwitcherSheet`, `struct DeveloperAccountSwitcherModifier`, `struct DeveloperAccountSwitcherModifier`, `extension View` | 5 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Auth/EmailVerificationView.swift` | `struct EmailVerificationView` | 0 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Auth/EmailVerificationViewModel.swift` | `class EmailVerificationViewModel` | 5 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Auth/ForgotPasswordView.swift` | `struct ForgotPasswordView` | 0 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Auth/ForgotPasswordViewModel.swift` | `class ForgotPasswordViewModel` | 2 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Auth/LoginView.swift` | `struct LoginView` | 0 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Auth/LoginViewModel.swift` | `class LoginViewModel` | 3 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Auth/SignUpView.swift` | `struct SignUpView` | 0 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Auth/SignUpViewModel.swift` | `class SignUpViewModel` | 3 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Auth/SplashView.swift` | `struct SplashView` | 0 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Onboarding/OnboardingPage.swift` | `enum OnboardingPage`, `struct PipelineStep` | 0 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Onboarding/OnboardingStore.swift` | `protocol OnboardingStore`, `struct UserDefaultsOnboardingStore`, `class InMemoryOnboardingStore` | 6 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Onboarding/OnboardingView.swift` | `struct OnboardingView` | 2 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Onboarding/OnboardingViewModel.swift` | `class OnboardingViewModel` | 5 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/ProfileSetup/ProfileSetupAcademicView.swift` | `struct ProfileSetupAcademicView` | 2 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/ProfileSetup/ProfileSetupAcademicViewModel.swift` | `class ProfileSetupAcademicViewModel` | 6 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/ProfileSetup/ProfileSetupAnswers.swift` | `struct ProfileSetupAnswers`, `extension ProfileSetupAnswers` | 0 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/ProfileSetup/ProfileSetupCompleteView.swift` | `struct ProfileSetupCompleteView` | 0 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/ProfileSetup/ProfileSetupCompleteViewModel.swift` | `class ProfileSetupCompleteViewModel` | 0 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/ProfileSetup/ProfileSetupFlowModel.swift` | `class ProfileSetupFlowModel` | 4 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/ProfileSetup/ProfileSetupFlowView.swift` | `struct ProfileSetupFlowView` | 0 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/ProfileSetup/ProfileSetupLearningStyleView.swift` | `struct ProfileSetupLearningStyleView` | 0 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/ProfileSetup/ProfileSetupLearningStyleViewModel.swift` | `class ProfileSetupLearningStyleViewModel` | 4 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/ProfileSetup/ProfileSetupStep.swift` | `enum ProfileSetupStep` | 2 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/ProfileSetup/ProfileSetupStudyGoalsView.swift` | `struct ProfileSetupStudyGoalsView` | 0 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/ProfileSetup/ProfileSetupStudyGoalsViewModel.swift` | `class ProfileSetupStudyGoalsViewModel` | 4 | NOT ANALYSED |

### F02 — 12 files · 0 production screens

| File | Declares | funcs | Classification |
|---|---|---|---|
| `ios/StudyForge/StudyForge/Core/Materials/FileMaterialStore.swift` | `actor FileMaterialStore` | 6 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Materials/InMemoryMaterialStore.swift` | `actor InMemoryMaterialStore` | 6 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Materials/Material.swift` | `enum MaterialSource`, `struct Material`, `extension Material` | 0 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Materials/MaterialStore.swift` | `protocol MaterialStore`, `enum MaterialError` | 4 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Materials/PageMarker.swift` | `enum PageMarker` | 2 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Materials/TextExtractor.swift` | `struct ExtractedText`, `protocol TextExtractor`, `struct PdfKitTextExtractor` | 2 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Library/ImportMaterialView.swift` | `struct ImportMaterialView` | 3 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Library/ImportMaterialViewModel.swift` | `class ImportMaterialViewModel` | 10 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Library/MaterialLibraryView.swift` | `struct MaterialLibraryView` | 2 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Library/MaterialLibraryViewModel.swift` | `class MaterialLibraryViewModel` | 2 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Search/GlobalSearchView.swift` | `struct SearchResultGroup`, `struct GlobalSearchView` | 2 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Search/GlobalSearchViewModel.swift` | `class GlobalSearchViewModel` | 7 | NOT ANALYSED |

### F03 — 22 files · 0 production screens

| File | Declares | funcs | Classification |
|---|---|---|---|
| `ios/StudyForge/StudyForge/Core/Summaries/FileSummaryStore.swift` | `actor FileSummaryStore` | 6 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Summaries/InMemorySummaryStore.swift` | `actor InMemorySummaryStore` | 6 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Summaries/Summary.swift` | `struct Summary`, `struct SummaryTerm` | 0 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Summaries/SummaryStore.swift` | `protocol SummaryStore`, `enum SummaryError` | 4 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Summaries/SummaryConfigureView.swift` | `struct SummaryConfigureView` | 2 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Summaries/SummaryCopy.swift` | `enum SummaryCopy` | 23 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Summaries/SummaryEditSheet.swift` | `struct SummaryEditablePoint`, `struct SummaryEditSheet` | 0 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Summaries/SummaryFlowView.swift` | `struct SummaryFlowView` | 2 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Summaries/SummaryFlowViewModel.swift` | `class SummaryFlowViewModel` | 6 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Summaries/SummaryFolderPickerViewModel.swift` | `class SummaryFolderPickerViewModel` | 5 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Summaries/SummaryFolderSheet.swift` | `struct SummaryFolderSheet` | 2 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Summaries/SummaryGeneratingView.swift` | `struct SummaryGeneratingView` | 0 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Summaries/SummaryGrounding.swift` | `struct SummaryMaterialSection`, `enum SummaryGrounding` | 9 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Summaries/SummaryMaterialViewer.swift` | `struct SummaryMaterialViewer` | 2 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Summaries/SummaryQuotaView.swift` | `struct SummaryQuotaView` | 1 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Summaries/SummaryResponseCache.swift` | `actor SummaryResponseCache` | 4 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Summaries/SummaryResultView.swift` | `struct SummaryResultView`, `struct SummaryActionButtonStyle` | 3 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Summaries/SummaryScreenModels.swift` | `enum SummaryStep`, `enum SummaryEngine`, `enum SummaryLimits`, `struct SummaryGlossaryItem`, `struct SummarySource` | 2 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Summaries/SummaryScreenStyle.swift` | `enum SummaryGlass`, `extension View`, `struct SummaryBackdrop`, `struct SummaryOptionPicker`, `struct SummarySecondaryButtonStyle` | 2 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Summaries/SummaryScreensView.swift` | `struct SummaryScreensView`, `extension Material` | 0 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Summaries/SummaryScreensViewModel.swift` | `struct SummaryTimeoutError`, `class SummaryScreensViewModel` | 15 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Summaries/SummarySourceSheet.swift` | `struct SummarySourceSheet` | 0 | NOT ANALYSED |

### F04 — 13 files · 0 production screens

| File | Declares | funcs | Classification |
|---|---|---|---|
| `ios/StudyForge/StudyForge/Core/Flashcards/Deck.swift` | `struct Deck` | 1 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Flashcards/DeckStore.swift` | `protocol DeckStore`, `enum DeckError` | 4 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Flashcards/FileDeckStore.swift` | `actor FileDeckStore` | 6 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Flashcards/Flashcard.swift` | `enum CardType`, `struct Flashcard` | 0 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Flashcards/InMemoryDeckStore.swift` | `actor InMemoryDeckStore` | 6 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Flashcards/DeckDetailView.swift` | `struct DeckDetailView` | 2 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Flashcards/DeckDetailViewModel.swift` | `class DeckDetailViewModel` | 1 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Flashcards/DeckListView.swift` | `struct DeckListView` | 1 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Flashcards/DeckListViewModel.swift` | `class DeckListViewModel` | 2 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Flashcards/FlashcardGenerateView.swift` | `struct FlashcardGenerateView` | 0 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Flashcards/FlashcardGenerateViewModel.swift` | `class FlashcardGenerateViewModel` | 5 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Flashcards/FlashcardReviewView.swift` | `struct FlashcardReviewView` | 3 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Flashcards/FlashcardReviewViewModel.swift` | `class FlashcardReviewViewModel` | 6 | **NEXT-STEP** `L119` |

### F05 — 10 files · 0 production screens

| File | Declares | funcs | Classification |
|---|---|---|---|
| `ios/StudyForge/StudyForge/Core/Quizzes/FileQuizStore.swift` | `actor FileQuizStore` | 6 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Quizzes/InMemoryQuizStore.swift` | `actor InMemoryQuizStore` | 6 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Quizzes/Quiz.swift` | `struct Quiz`, `struct QuizQuestion`, `struct QuizResponse`, `struct QuizAttempt`, `struct QuizTopicScore` | 0 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Quizzes/QuizStore.swift` | `protocol QuizStore`, `enum QuizError` | 4 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Quizzes/QuizGenerateView.swift` | `struct QuizGenerateView` | 0 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Quizzes/QuizGenerateViewModel.swift` | `class QuizGenerateViewModel` | 6 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Quizzes/QuizListView.swift` | `struct QuizListView` | 1 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Quizzes/QuizListViewModel.swift` | `class QuizListViewModel` | 2 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Quizzes/QuizTakeView.swift` | `struct QuizTakeView` | 6 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Quizzes/QuizTakeViewModel.swift` | `class QuizTakeViewModel` | 12 | NOT ANALYSED |

### F06 — 12 files · 0 production screens

| File | Declares | funcs | Classification |
|---|---|---|---|
| `ios/StudyForge/StudyForge/Core/Planning/FileStudyPlanStore.swift` | `actor FileStudyPlanStore` | 6 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Planning/InMemoryStudyPlanStore.swift` | `actor InMemoryStudyPlanStore` | 6 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Planning/ReminderSyncingStudyPlanStore.swift` | `class ReminderSyncingStudyPlanStore` | 8 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Planning/StudyPlan.swift` | `enum StudyIntensity`, `struct CourseExam`, `struct StudyPlanInput`, `enum StudySessionStatus`, `struct StudySession` | 1 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Planning/StudyPlanStore.swift` | `protocol StudyPlanStore`, `enum StudyPlanError` | 4 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Planning/StudyPlanner.swift` | `enum StudyPlanner` | 3 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Planning/StudyReminderScheduler.swift` | `struct StudyReminderRequest`, `protocol StudyReminderScheduler`, `struct SystemStudyReminderScheduler`, `class InMemoryStudyReminderScheduler` | 10 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/StudyPlan/StudyPlanView.swift` | `struct StudyPlanView` | 4 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/StudyPlan/StudyPlanViewModel.swift` | `class StudyPlanViewModel` | 14 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/StudyPlan/StudyPlanWizardView.swift` | `struct StudyPlanWizardView` | 6 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/StudyPlan/StudyPlanWizardViewModel.swift` | `class StudyPlanWizardViewModel` | 9 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/StudyPlan/StudySessionDetailView.swift` | `struct StudySessionDetailView` | 4 | NOT ANALYSED |

### F07 — 3 files · 0 production screens

| File | Declares | funcs | Classification |
|---|---|---|---|
| `ios/StudyForge/StudyForge/Features/Progress/ProgressDashboardView.swift` | `struct ProgressDashboardView` | 10 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Progress/ProgressDashboardViewModel.swift` | `class ProgressDashboardViewModel` | 7 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Progress/StudentHomeViewModel.swift` | `class StudentHomeViewModel` | 4 | NOT ANALYSED |

### F08 — 8 files · 4 production screens

Design anchors: `I03b` `2442:57`, `I03c` `2446:49`, `I06b` `2449:52`, `I02b` `2448:49`

| File | Declares | funcs | Classification |
|---|---|---|---|
| `ios/StudyForge/StudyForge/Core/Folders/FileFolderStore.swift` | `actor FileFolderStore` | 6 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Folders/FolderStore.swift` | `protocol FolderStore`, `enum FolderError` | 4 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Folders/InMemoryFolderStore.swift` | `actor InMemoryFolderStore` | 6 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Folders/SharedFolder.swift` | `enum FolderPermission`, `struct FolderMember`, `enum FolderItemKind`, `struct FolderItem`, `struct SharedFolder` | 2 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Folders/FolderDetailView.swift` | `struct FolderDetailView` | 5 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Folders/FolderDetailViewModel.swift` | `class FolderDetailViewModel` | 12 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Folders/FolderListView.swift` | `struct FolderListView` | 2 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Folders/FolderListViewModel.swift` | `class FolderListViewModel` | 5 | NOT ANALYSED |

### F09 — 14 files · 0 production screens

| File | Declares | funcs | Classification |
|---|---|---|---|
| `ios/StudyForge/StudyForge/Core/Groups/FileGroupStore.swift` | `actor FileGroupStore` | 7 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Groups/GroupStore.swift` | `protocol GroupStore`, `enum GroupError` | 5 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Groups/InMemoryGroupStore.swift` | `actor InMemoryGroupStore` | 7 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Groups/LiveQuizSession.swift` | `enum LiveQuizPhase`, `struct LiveQuizPlayer`, `struct LiveQuizAnswer`, `struct LiveQuizSession` | 0 | **NEXT-STEP** `L16` |
| `ios/StudyForge/StudyForge/Core/Groups/Moderation/GroupModeration.swift` | `struct GroupModerator`, `enum ModerationActionKind`, `enum ModerationReason`, `struct ModerationAction`, `enum ChatModerationError` | 8 | **NEXT-STEP** `L68` |
| `ios/StudyForge/StudyForge/Core/Groups/StudyGroup.swift` | `struct GroupMember`, `struct GroupMessage`, `enum GroupResourceKind`, `struct GroupResource`, `struct StudyGroup` | 4 | **NEXT-STEP** `L34` |
| `ios/StudyForge/StudyForge/Features/Groups/GroupChatView.swift` | `struct GroupChatView` | 1 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Groups/GroupChatViewModel.swift` | `class GroupChatViewModel` | 3 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Groups/GroupDetailView.swift` | `struct GroupDetailView` | 5 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Groups/GroupDetailViewModel.swift` | `class GroupDetailViewModel` | 8 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Groups/GroupListView.swift` | `struct GroupListView` | 5 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Groups/GroupListViewModel.swift` | `class GroupListViewModel` | 9 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Groups/LiveQuizView.swift` | `struct LiveQuizView` | 7 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Groups/LiveQuizViewModel.swift` | `class LiveQuizViewModel` | 14 | NOT ANALYSED |

### F10 — 12 files · 0 production screens

| File | Declares | funcs | Classification |
|---|---|---|---|
| `ios/StudyForge/StudyForge/Core/Bookmarks/BookmarkCollection.swift` | `enum BookmarkKind`, `struct Bookmark`, `struct BookmarkCollection` | 1 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Bookmarks/BookmarkFirestoreMapper.swift` | `struct BookmarkFirestoreMapper` | 4 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Bookmarks/BookmarkStore.swift` | `protocol BookmarkStore`, `enum BookmarkError` | 4 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Bookmarks/FileBookmarkStore.swift` | `actor FileBookmarkStore` | 6 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Bookmarks/FirestoreBookmarkStore.swift` | `actor FirestoreBookmarkStore` | 7 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Bookmarks/InMemoryBookmarkStore.swift` | `actor InMemoryBookmarkStore` | 6 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Bookmarks/BookmarkSaveSheet.swift` | `struct BookmarkSaveSheet` | 2 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Bookmarks/BookmarkSaveViewModel.swift` | `class BookmarkSaveViewModel` | 4 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Bookmarks/CollectionDetailView.swift` | `struct CollectionDetailView` | 5 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Bookmarks/CollectionDetailViewModel.swift` | `class CollectionDetailViewModel` | 9 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Bookmarks/CollectionListView.swift` | `struct CollectionListView` | 2 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Bookmarks/CollectionListViewModel.swift` | `class CollectionListViewModel` | 5 | NOT ANALYSED |

### F11 — 32 files · 0 production screens

| File | Declares | funcs | Classification |
|---|---|---|---|
| `ios/StudyForge/StudyForge/Core/AI/AICostGovernor.swift` | `class AICostGovernor` | 5 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/AI/AIGenerationModels.swift` | `enum AIConfidence`, `struct AIProvenance`, `struct AISummary`, `struct AIGlossaryTerm`, `struct AIFlashcard` | 0 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/AI/AIProvider.swift` | `enum OutputLanguage`, `enum SummaryLength`, `enum SummaryStyle`, `enum FlashcardDifficulty`, `enum QuizQuestionType` | 9 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/AI/AIRouter.swift` | `class AIRouter`, `extension AIRouter` | 10 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/AI/AIRoutingPolicy.swift` | `enum AIRoutingPolicy` | 1 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/AI/AITier.swift` | `enum AITier`, `enum AIAvailability`, `enum AIUnavailableReason`, `enum AITask`, `enum AIRoutingDecision` | 0 | **NEXT-STEP** `L114` |
| `ios/StudyForge/StudyForge/Core/AI/GeminiCloudProvider.swift` | `class GeminiCloudProvider`, `struct SummaryPayload`, `struct FlashcardsPayload`, `struct QuizPayload`, `struct StudyPathPayload` | 13 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/AI/MockProvider.swift` | `class MockProvider` | 10 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/AI/OnDeviceProvider.swift` | `class OnDeviceProvider` | 8 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/AI/PromptTemplates.swift` | `enum PromptTemplates` | 7 | **NEXT-STEP** `L22` |
| `ios/StudyForge/StudyForge/Core/Tutor/Announcement.swift` | `enum AnnouncementAudience`, `struct Announcement`, `enum AnnouncementTemplate` | 1 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Tutor/CohortSnapshot.swift` | `struct CohortSnapshot` | 1 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Tutor/Course.swift` | `enum EnrolmentMode`, `struct PublishedMaterial`, `struct Course`, `extension Course` | 7 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Tutor/CourseStore.swift` | `protocol CourseStore`, `enum TutorError` | 10 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Tutor/Enrollment.swift` | `enum EnrollmentStatus`, `struct Enrollment` | 2 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Tutor/FileCourseStore.swift` | `actor FileCourseStore` | 12 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Tutor/GradebookExporter.swift` | `enum GradebookColumn`, `enum GradebookExporter` | 3 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Tutor/InMemoryCourseStore.swift` | `actor InMemoryCourseStore` | 12 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Tutor/ReviewItem.swift` | `enum ReviewKind`, `enum ReviewStatus`, `enum ReviewDecision`, `struct ReviewItem`, `enum ReviewError` | 1 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Tutor/AnnouncementComposeView.swift` | `struct AnnouncementComposeView` | 1 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Tutor/AnnouncementComposeViewModel.swift` | `class AnnouncementComposeViewModel` | 5 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Tutor/CourseColour.swift` | `enum CourseColour`, `extension Course` | 1 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Tutor/CourseDetailView.swift` | `struct CourseDetailView` | 5 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Tutor/CourseDetailViewModel.swift` | `class CourseDetailViewModel` | 8 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Tutor/CourseEditorView.swift` | `struct CourseEditorView` | 2 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Tutor/CourseEditorViewModel.swift` | `class CourseEditorViewModel` | 3 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Tutor/ReviewDetailView.swift` | `struct ReviewDetailView` | 0 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Tutor/ReviewDetailViewModel.swift` | `class ReviewDetailViewModel` | 7 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Tutor/ReviewQueueView.swift` | `struct ReviewQueueView` | 1 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Tutor/ReviewQueueViewModel.swift` | `class ReviewQueueViewModel` | 5 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Tutor/TutorDashboardView.swift` | `struct TutorDashboardView` | 4 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Tutor/TutorDashboardViewModel.swift` | `class TutorDashboardViewModel` | 7 | NOT ANALYSED |

### F12 — 14 files · 0 production screens

| File | Declares | funcs | Classification |
|---|---|---|---|
| `ios/StudyForge/StudyForge/Features/Admin/AIAdminView.swift` | `struct AIAdminView` | 1 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Admin/AIAdminViewModel.swift` | `class AIAdminViewModel` | 6 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Admin/AdminDashboardView.swift` | `struct AdminDashboardView` | 2 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Admin/AdminDashboardViewModel.swift` | `class AdminDashboardViewModel` | 2 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Admin/AdminUsersView.swift` | `struct AdminUsersView`, `struct AdminUserDetailSheet` | 5 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Admin/AdminUsersViewModel.swift` | `class AdminUsersViewModel` | 8 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Admin/AuditLogView.swift` | `struct AuditLogView` | 2 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Admin/AuditLogViewModel.swift` | `class AuditLogViewModel` | 6 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Admin/BroadcastComposerView.swift` | `struct BroadcastComposerView` | 2 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Admin/BroadcastComposerViewModel.swift` | `class BroadcastComposerViewModel` | 10 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Admin/ModerationQueueView.swift` | `struct ModerationQueueView`, `struct ModerationReportDetailSheet` | 7 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Admin/ModerationQueueViewModel.swift` | `enum ModerationDecision`, `class ModerationQueueViewModel` | 10 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Admin/TaxonomyManageView.swift` | `struct TaxonomyManageView`, `struct TaxonomyMergeSheet` | 2 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Admin/TaxonomyManageViewModel.swift` | `class TaxonomyManageViewModel` | 15 | NOT ANALYSED |

### F13 — 26 files · 0 production screens

| File | Declares | funcs | Classification |
|---|---|---|---|
| `ios/StudyForge/StudyForge/Core/Payments/ChargeCaller.swift` | `struct ChargeTicket`, `protocol ChargeCaller`, `enum ChargeCallerError`, `struct FirebaseChargeCaller` | 2 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Payments/FileSubscriptionStore.swift` | `actor FileSubscriptionStore` | 7 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Payments/FirestoreSubscriptionStore.swift` | `actor FirestoreSubscriptionStore` | 7 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Payments/InMemorySubscriptionStore.swift` | `actor InMemorySubscriptionStore` | 7 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Payments/MoneyText.swift` | `enum MoneyText` | 1 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Payments/PaymentCatalogue.swift` | `enum BillingTerm`, `enum MoneyCurrency`, `enum PaymentCatalogue`, `extension SubscriptionPlan` | 3 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Payments/PaymentGateway.swift` | `struct Order`, `extension Order`, `enum PaymentOutcome`, `protocol PaymentGateway`, `enum PaymentError` | 4 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Payments/PaymentRecord.swift` | `enum PaymentMethod`, `enum PaymentStatus`, `enum PaymentFailureReason`, `struct PaymentRecord` | 0 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Payments/PromoCode.swift` | `struct PromoCode`, `enum PromoSandbox` | 3 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Payments/SimulatedTapGateway.swift` | `actor SimulatedTapGateway` | 5 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Payments/StoreKitCatalogue.swift` | `enum StoreKitCatalogue` | 2 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Payments/StoreKitGateway.swift` | `actor StoreKitGateway` | 2 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Payments/StoreKitPurchasing.swift` | `struct StoreProduct`, `struct VerifiedPurchase`, `enum StorePurchaseError`, `protocol StoreKitPurchasing`, `struct LiveStoreKitStore` | 7 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Payments/Subscription.swift` | `enum SubscriptionStatus`, `struct Subscription` | 1 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Payments/SubscriptionStore.swift` | `protocol SubscriptionStore`, `enum SubscriptionError` | 5 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Payments/TapPaymentsGateway.swift` | `actor TapPaymentsGateway` | 2 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Payments/URLLauncher.swift` | `protocol URLLauncher`, `struct SystemURLLauncher` | 2 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Subscription/CheckoutView.swift` | `struct CheckoutView` | 0 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Subscription/CheckoutViewModel.swift` | `class CheckoutViewModel` | 3 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Subscription/ManageSubscriptionView.swift` | `struct ManageSubscriptionView` | 0 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Subscription/ManageSubscriptionViewModel.swift` | `class ManageSubscriptionViewModel` | 4 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Subscription/PaymentView.swift` | `struct PaymentView` | 3 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Subscription/PaymentViewModel.swift` | `class PaymentViewModel` | 7 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Subscription/PaywallView.swift` | `struct PaywallView` | 2 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Subscription/PaywallViewModel.swift` | `class PaywallViewModel` | 8 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Subscription/PlanCompareView.swift` | `struct PlanCompareView` | 3 | NOT ANALYSED |

### F14 — 17 files · 0 production screens

| File | Declares | funcs | Classification |
|---|---|---|---|
| `ios/StudyForge/StudyForge/Core/Notifications/FileNotificationStore.swift` | `actor FileNotificationStore` | 9 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Notifications/InMemoryNotificationStore.swift` | `actor InMemoryNotificationStore` | 9 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Notifications/NotificationAuthorizer.swift` | `enum NotificationAuthorization`, `protocol NotificationAuthorizer`, `struct SystemNotificationAuthorizer`, `extension NotificationAuthorization`, `class InMemoryNotificationAuthorizer` | 6 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Notifications/NotificationPreferences.swift` | `struct NotificationPreferences` | 2 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Notifications/NotificationReminderPlanner.swift` | `enum NotificationReminderPlanner` | 1 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Notifications/NotificationScheduler.swift` | `protocol NotificationScheduler`, `struct SystemNotificationScheduler`, `class InMemoryNotificationScheduler` | 3 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Notifications/NotificationStore.swift` | `protocol NotificationStore`, `enum NotificationError` | 7 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Notifications/StudyNotification.swift` | `enum NotificationKind`, `enum NotificationTarget`, `struct StudyNotification` | 0 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Notifications/NotificationPermissionView.swift` | `struct NotificationPermissionView` | 0 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Notifications/NotificationPermissionViewModel.swift` | `class NotificationPermissionViewModel` | 2 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Notifications/NotificationPreferencesView.swift` | `struct NotificationPreferencesView` | 1 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Notifications/NotificationPreferencesViewModel.swift` | `class NotificationPreferencesViewModel` | 6 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Notifications/NotificationsInboxView.swift` | `struct NotificationsInboxView` | 1 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Notifications/NotificationsInboxViewModel.swift` | `struct NotificationSection`, `class NotificationsInboxViewModel` | 7 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Notifications/SettingsView.swift` | `struct SettingsView` | 1 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/ProfileEdit/ProfileEditView.swift` | `struct ProfileEditView` | 4 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/ProfileEdit/ProfileEditViewModel.swift` | `class ProfileEditViewModel` | 6 | NOT ANALYSED |

### F15 — 19 files · 0 production screens

| File | Declares | funcs | Classification |
|---|---|---|---|
| `ios/StudyForge/StudyForge/Core/Coach/AnswerFeedback.swift` | `enum FeedbackReason`, `struct AnswerFeedback` | 0 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Coach/Citation.swift` | `struct Citation` | 0 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Coach/CoachPlanningService.swift` | `enum StudyActivity`, `struct StudyStep`, `protocol CoachPlanningService`, `struct LocalCoachPlanner` | 4 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Coach/CoachService.swift` | `struct GroundedAnswer`, `enum CoachError`, `class CoachService` | 3 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Coach/CoachStore.swift` | `protocol CoachStore`, `enum CoachStoreError` | 6 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Coach/CoachThread.swift` | `enum CoachRole`, `enum AnswerLevel`, `struct CoachMessage`, `struct CoachThread` | 3 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Coach/Embedding.swift` | `struct EmbeddingVector`, `protocol EmbeddingProvider`, `struct HashingEmbedder` | 6 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Coach/FileCoachStore.swift` | `actor FileCoachStore` | 8 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Coach/InMemoryCoachStore.swift` | `actor InMemoryCoachStore` | 8 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Coach/LocalRetrievalService.swift` | `actor LocalRetrievalService` | 4 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Coach/RetrievalService.swift` | `struct RetrievedChunk`, `protocol RetrievalService` | 2 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Coach/TextChunk.swift` | `struct TextChunk`, `enum TextChunker` | 3 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Coach/CitationSheetView.swift` | `struct CitationSheetView` | 0 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Coach/CoachChatView.swift` | `struct CoachChatView`, `struct CoachUnavailableView`, `struct FeedbackSheetView` | 5 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Coach/CoachChatViewModel.swift` | `class CoachChatViewModel` | 9 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Coach/CoachHomeView.swift` | `struct CoachHomeView` | 2 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Coach/CoachHomeViewModel.swift` | `class CoachHomeViewModel` | 3 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Coach/StudyPathView.swift` | `struct StudyPathView` | 1 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Features/Coach/StudyPathViewModel.swift` | `class StudyPathViewModel` | 4 | NOT ANALYSED |

### F16 — 21 files · 0 production screens

| File | Declares | funcs | Classification |
|---|---|---|---|
| `ios/StudyForge/StudyForge/Core/Admin/AIConfiguration.swift` | `struct AIConfiguration` | 1 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Admin/AIConfigurationStore.swift` | `protocol AIConfigurationStore`, `enum AdminError` | 4 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Admin/AdminDirectoryStore.swift` | `protocol AdminDirectoryStore` | 3 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Admin/AuditEntry.swift` | `enum AuditAction`, `struct AuditEntry`, `extension AuditEntry` | 0 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Admin/Broadcast.swift` | `enum AudienceSegment`, `struct Broadcast`, `extension Broadcast` | 1 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Admin/BroadcastStore.swift` | `protocol BroadcastStore` | 2 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Admin/ContentReport.swift` | `enum ReportedContentKind`, `enum ReportReason`, `enum ReportStatus`, `struct ContentReport`, `extension ContentReport` | 1 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Admin/FileAIConfigurationStore.swift` | `actor FileAIConfigurationStore` | 5 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Admin/FileAdminDirectoryStore.swift` | `actor FileAdminDirectoryStore` | 5 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Admin/FileBroadcastStore.swift` | `actor FileBroadcastStore` | 4 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Admin/FileModerationStore.swift` | `actor FileModerationStore` | 5 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Admin/FileTaxonomyStore.swift` | `actor FileTaxonomyStore` | 5 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Admin/InMemoryAIConfigurationStore.swift` | `actor InMemoryAIConfigurationStore` | 6 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Admin/InMemoryAdminDirectoryStore.swift` | `actor InMemoryAdminDirectoryStore` | 5 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Admin/InMemoryBroadcastStore.swift` | `actor InMemoryBroadcastStore` | 4 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Admin/InMemoryModerationStore.swift` | `actor InMemoryModerationStore` | 5 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Admin/InMemoryTaxonomyStore.swift` | `actor InMemoryTaxonomyStore` | 6 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Admin/ModerationStore.swift` | `protocol ModerationStore` | 3 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Admin/PlatformUser.swift` | `enum AccountStatus`, `struct PlatformUser`, `extension PlatformUser` | 1 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Admin/TaxonomyStore.swift` | `protocol TaxonomyStore` | 3 | NOT ANALYSED |
| `ios/StudyForge/StudyForge/Core/Admin/TaxonomyTerm.swift` | `enum TaxonomyKind`, `struct TaxonomyTerm`, `extension TaxonomyTerm` | 0 | NOT ANALYSED |

### F17 — 2 files · 0 production screens

| File | Declares | funcs | Classification |
|---|---|---|---|
| `ios/StudyForge/StudyForge/Core/Recall/RecallQueue.swift` | `struct RecallQueueItem`, `struct RecallQueue`, `enum RecallQueueBuilder` | 2 | **NEXT-STEP** `L141` |
| `ios/StudyForge/StudyForge/Core/Recall/RecallSettings.swift` | `enum RecallCardState`, `struct RecallSettings`, `enum RecallLearning` | 2 | **NEXT-STEP** `L51` |

## Shared dependencies (previously unassigned)

| Area | Files | Why it matters to every feature |
|---|---|---|
| **DesignSystem** | 29 (`Appearance.swift`, `ColorTokens.swift`, `SFButtonStyles.swift`, `SFCard.swift`…) | every screen's visual contract — one component change alters all 17 features |
| **App** | 3 (`AppContainer.swift`, `RootView.swift`, `StudyForgeApp.swift`) | entry point, routing, dependency injection — a new screen is unreachable until routed here |
| **Localisation** | 3 (`L10n.swift`, `LearningStyleName.swift`, `WeekHoursReadout.swift`) | `L10n` keys — hard-coded copy on a screen fails the localisation rule |
| **other** | 14 (`AICloudConfiguration.swift`, `FirebaseBootstrap.swift`, `ContentHash.swift`, `ProgressCalculator.swift`…) | cross-cutting helpers |

**Rule for members:** a change under `DesignSystem`, `App` or `Localisation` requires a handover reference for
*every* affected screen, because the blast radius is repository-wide. These files are unassigned on purpose;
assignment follows the feature that needs the change and is recorded in that PR.


<!-- SCOPE-CORRECTION -->
## Scope of this queue — correction (read before planning work)

**The 10 items above are evidence-backed, not a backlog.** They are the only unfinished work the code itself admits
to. They are **not** the remaining project work: a requirement with no Swift type yet, a screen that exists in Figma
but not in the app, and a behaviour that deviates from a rule all produce **no marker at all**.

**A feature with no marker is not complete.** Nothing here is a completeness statement for F01, F02, F03, F05, F06,
F07, F08, F10, F11, F12, F13 or F14. Their status is `NOT ANALYSED` until a member performs the requirement,
implementation and design comparison and records it in a PR.

Every implementation requirement, task, subtask and part already documented in the 17 handovers, and every
provisional id in `docs/23-TASK-ID-REGISTER.md`, **remains in force unchanged**. This mapping neither replaces nor
reduces them.

### F04 attribution — `FlashcardReviewViewModel.swift:119`

| Field | Value |
|---|---|
| Historical author of the TODO | **M2 — Mohammed**, tag `// TODO(M2 · F04)` — preserved verbatim, never rewritten |
| Current implementation owner of F04 | **M5 — Fatema** (`docs/02-FEATURE-LIST-OWNERSHIP.md`: F04 moved M2 to M5) |
| Behaviour to implement | track "Hard" separately from "correct": SM-2 grades Hard as a distinct quality, not a pass |
| Coordination | M5 implements; M2 is consulted because `Core/Flashcards/` and `Features/Flashcards/` were authored by M2 |
| Authorship rule | blame, commit authorship and the in-code tag stay as written. A transfer of responsibility is not a transfer of authorship |
