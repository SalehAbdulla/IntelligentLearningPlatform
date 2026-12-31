//
//  L10n.swift
//  StudyForge
//
//  Typed access to user-facing copy.
//
//  WHY TYPES RATHER THAN RAW STRINGS
//  ----------------------------------
//  `NSLocalizedString("auth.login.titel", …)`, note the typo, compiles happily and
//  renders the literal key `auth.login.titel` on screen. Nothing fails; you find out
//  in a screenshot. Modelling keys as an enum moves that class of bug to the compiler,
//  and `L10nTests` additionally asserts every case resolves to a real translation, so
//  a key that exists in code but not in `Localizable.strings` is caught by a test
//  rather than by a user.
//
//  The screen code therefore never contains a localisation key as a bare string, which
//  is what makes "no hard-coded user-facing strings" (docs/04 §8) checkable rather than
//  aspirational.
//

import Foundation

/// Every user-facing string in the app, by key.
///
/// Add a case here AND the matching entry in **both** `en.lproj` and `ar.lproj`,
/// `tools/check-strings.py` fails the build if the two catalogues disagree, and
/// `L10nTests` fails if this enum and the catalogue disagree.
enum L10n: String, CaseIterable, Sendable {

    // MARK: Common
    case appName            = "common.appName"
    case commonContinue     = "common.continue"
    case commonNext         = "common.next"
    case commonSkip         = "common.skip"
    case commonCancel       = "common.cancel"
    case commonDone         = "common.done"
    case commonRetry        = "common.retry"
    case commonBack         = "common.back"
    case commonClose        = "common.close"
    case commonLoading      = "common.loading"
    case commonShowPassword = "common.showPassword"
    case commonHidePassword = "common.hidePassword"
    case commonDelete       = "common.delete"

    // MARK: A01 Splash
    case splashTagline      = "auth.splash.tagline"
    case splashChecking     = "auth.splash.checking"

    // MARK: A07 Log in
    case loginTitle         = "auth.login.title"
    case loginSubtitle      = "auth.login.subtitle"
    case loginEmail         = "auth.login.email"
    case loginPassword      = "auth.login.password"
    case loginForgot        = "auth.login.forgotPassword"
    case loginSubmit        = "auth.login.submit"
    case loginSubmitting    = "auth.login.submitting"
    case loginNoAccount     = "auth.login.noAccount"
    case loginCreateAccount = "auth.login.createAccount"
    case loginErrorTitle    = "auth.login.errorTitle"

    // MARK: A05 Sign up
    case signUpTitle          = "auth.signUp.title"
    case signUpSubtitle       = "auth.signUp.subtitle"
    case signUpName           = "auth.signUp.name"
    case signUpNameHint       = "auth.signUp.nameHint"
    case signUpEmail          = "auth.signUp.email"
    case signUpPassword       = "auth.signUp.password"
    case signUpPasswordHint   = "auth.signUp.passwordHint"
    case signUpSubmit         = "auth.signUp.submit"
    case signUpSubmitting     = "auth.signUp.submitting"
    case signUpHaveAccount    = "auth.signUp.haveAccount"
    case signUpLogIn          = "auth.signUp.logIn"
    case signUpTermsPrefix    = "auth.signUp.termsPrefix"
    case signUpTerms          = "auth.signUp.terms"
    case signUpTermsJoiner    = "auth.signUp.termsJoiner"
    case signUpPrivacy        = "auth.signUp.privacy"
    case signUpTermsUnavailable = "auth.signUp.termsUnavailable"
    case signUpErrorTitle     = "auth.signUp.errorTitle"

    // MARK: Password strength
    case strengthLabel        = "auth.strength.label"
    case strengthWeak         = "auth.strength.weak"
    case strengthFair         = "auth.strength.fair"
    case strengthStrong       = "auth.strength.strong"
    case strengthRuleLength   = "auth.strength.rule.length"
    case strengthRuleNumber   = "auth.strength.rule.number"
    case strengthRuleSymbol   = "auth.strength.rule.symbol"

    // MARK: A08 Forgot password
    case forgotTitle        = "auth.forgot.title"
    case forgotSubtitle     = "auth.forgot.subtitle"
    case forgotEmail        = "auth.forgot.email"
    case forgotSubmit       = "auth.forgot.submit"
    case forgotSubmitting   = "auth.forgot.submitting"
    case forgotSuccessTitle = "auth.forgot.successTitle"
    case forgotSuccessBody  = "auth.forgot.successBody"
    case forgotBackToLogin  = "auth.forgot.backToLogin"
    case forgotRemembered   = "auth.forgot.remembered"
    case forgotErrorTitle   = "auth.forgot.errorTitle"

    // MARK: A02–A04 Onboarding
    case onboardingSkip        = "onboarding.skip"
    case onboardingSkipHint    = "onboarding.skip.hint"
    case onboardingNext        = "onboarding.next"
    case onboardingGetStarted  = "onboarding.getStarted"
    case onboardingPageIndicator = "onboarding.pageIndicator"
    case onboardingStepIndicator = "onboarding.stepIndicator"

    case onboardingValuePropTitle = "onboarding.valueProp.title"
    case onboardingValuePropBody  = "onboarding.valueProp.body"

    case onboardingHowItWorksTitle = "onboarding.howItWorks.title"
    case onboardingHowItWorksBody  = "onboarding.howItWorks.body"
    case onboardingStepUploadTitle   = "onboarding.step.upload.title"
    case onboardingStepUploadBody    = "onboarding.step.upload.body"
    case onboardingStepGenerateTitle = "onboarding.step.generate.title"
    case onboardingStepGenerateBody  = "onboarding.step.generate.body"
    case onboardingStepPlanTitle     = "onboarding.step.plan.title"
    case onboardingStepPlanBody      = "onboarding.step.plan.body"
    case onboardingStepPractiseTitle = "onboarding.step.practise.title"
    case onboardingStepPractiseBody  = "onboarding.step.practise.body"

    case onboardingPrivacyTitle    = "onboarding.privacy.title"
    case onboardingPrivacyBody     = "onboarding.privacy.body"
    case onboardingPrivacyOnDevice = "onboarding.privacy.onDevice"
    case onboardingPrivacyCloud    = "onboarding.privacy.cloud"
    case onboardingPrivacyTraining = "onboarding.privacy.training"

    // MARK: A06 Email verification
    case verifyTitle        = "auth.verify.title"
    case verifyBody         = "auth.verify.body"
    case verifyResend       = "auth.verify.resend"
    case verifyResendIn     = "auth.verify.resendIn"
    case verifyResendSent   = "auth.verify.resendSent"
    case verifyCheckNow     = "auth.verify.checkNow"
    case verifyChecking     = "auth.verify.checking"
    case verifySpamHint     = "auth.verify.spamHint"
    case verifyWrongAddress = "auth.verify.wrongAddress"
    /// The underlined sign-out link on A06 (was the `wrongAddress` sentence).
    case verifySignOut      = "auth.verify.signOut"
    case verifyNotYetTitle  = "auth.verify.notYetTitle"
    case verifyNotYetBody   = "auth.verify.notYetBody"

    // MARK: Session
    case sessionSignedInAs        = "session.signedInAs"
    case sessionSignOut           = "session.signOut"

    // MARK: Home placeholder (capability read-out)
    case homeCapabilitiesHeading = "home.capabilities.heading"
    case homeRoleLabel           = "home.role.label"
    case homePlanLabel           = "home.plan.label"

    // MARK: Roles and plans
    case sessionRoleStudent       = "session.role.student"
    case sessionRoleTutor         = "session.role.tutor"
    case sessionRoleAdmin         = "session.role.admin"
    case sessionRoleStudents      = "session.role.students"
    case sessionRoleTutors        = "session.role.tutors"
    case sessionRoleAdmins        = "session.role.admins"
    case sessionPlanFree          = "session.plan.free"
    case sessionPlanPlus          = "session.plan.plus"
    case sessionPlanPro           = "session.plan.pro"
    case homeTutorStudioLabel    = "home.tutorStudio.label"
    case homeStudyGroupsLabel    = "home.studyGroups.label"
    case homeAvailable           = "home.available"
    case homeUnavailable         = "home.unavailable"

    // MARK: B01 Profile setup, academic
    case profileAcademicTitle                 = "profile.academic.title"
    case profileAcademicSubtitle              = "profile.academic.subtitle"
    case profileAcademicUniversity            = "profile.academic.university"
    case profileAcademicUniversityPlaceholder = "profile.academic.universityPlaceholder"
    case profileAcademicMajor                 = "profile.academic.major"
    case profileAcademicMajorHint             = "profile.academic.majorHint"
    case profileAcademicYear                  = "profile.academic.year"
    case profileAcademicCourses               = "profile.academic.courses"
    case profileAcademicCoursesEmpty          = "profile.academic.coursesEmpty"
    case profileAcademicAddCourse             = "profile.academic.addCourse"
    case profileAcademicAddCoursePlaceholder  = "profile.academic.addCoursePlaceholder"
    case profileAcademicSubmitting            = "profile.academic.submitting"
    case profileAcademicErrorUniversity       = "profile.academic.error.university"
    case profileAcademicErrorMajor            = "profile.academic.error.major"
    case profileAcademicErrorYear             = "profile.academic.error.year"
    case profileAcademicErrorCourses          = "profile.academic.error.courses"

    // MARK: Profile wizard (shared across steps)

    /// "Step %d of %d", one key for the whole wizard. Per-step copies would be the same
    /// sentence three times, and the first one edited would be the only one that changed.
    case profileStep = "profile.step"

    // MARK: B02 Profile setup, learning style
    case profileLearningStyleTitle           = "profile.learningStyle.title"
    case profileLearningStyleSubtitle        = "profile.learningStyle.subtitle"
    case profileLearningStyleSubmitting      = "profile.learningStyle.submitting"
    case profileLearningStyleError           = "profile.learningStyle.error"

    case profileStyleVisualTitle             = "profile.learningStyle.visual.title"
    case profileStyleVisualPreview           = "profile.learningStyle.visual.preview"
    case profileStyleVerbalTitle             = "profile.learningStyle.verbal.title"
    case profileStyleVerbalPreview           = "profile.learningStyle.verbal.preview"
    case profileStyleReadWriteTitle          = "profile.learningStyle.readWrite.title"
    case profileStyleReadWritePreview        = "profile.learningStyle.readWrite.preview"
    case profileStyleKinestheticTitle        = "profile.learningStyle.kinesthetic.title"
    case profileStyleKinestheticPreview      = "profile.learningStyle.kinesthetic.preview"

    // MARK: B03 Profile setup, study goals
    case profileStudyGoalsTitle              = "profile.studyGoals.title"
    case profileStudyGoalsSubtitle           = "profile.studyGoals.subtitle"
    case profileStudyGoalsSubmitting         = "profile.studyGoals.submitting"
    case profileStudyGoalsFinish             = "profile.studyGoals.finish"
    case profileStudyGoalsHoursLabel         = "profile.studyGoals.hoursLabel"
    case profileStudyGoalsGradeLabel         = "profile.studyGoals.gradeLabel"
    case profileStudyGoalsGradeError         = "profile.studyGoals.gradeError"

    /// The four plural categories of the hours readout, see `WeekHoursReadout` for why a
    /// count needs four keys, one for each category the slider can reach.
    case profileStudyGoalsHoursOne           = "profile.studyGoals.hours.one"
    case profileStudyGoalsHoursTwo           = "profile.studyGoals.hours.two"
    case profileStudyGoalsHoursFew           = "profile.studyGoals.hours.few"
    case profileStudyGoalsHoursMany          = "profile.studyGoals.hours.many"

    // MARK: B04 Profile setup, complete
    case profileCompleteTitle                = "profile.complete.title"
    case profileCompleteSubtitle             = "profile.complete.subtitle"
    case profileCompleteSummaryHeading       = "profile.complete.summaryHeading"
    case profileCompleteGoToDashboard        = "profile.complete.goToDashboard"

    /// The summary-row labels, one per field the wizard may have collected.
    case profileCompleteUniversity           = "profile.complete.university"
    case profileCompleteMajor                = "profile.complete.major"
    case profileCompleteYear                 = "profile.complete.year"
    case profileCompleteCourses              = "profile.complete.courses"
    case profileCompleteLearningStyle        = "profile.complete.learningStyle"
    case profileCompleteHours                = "profile.complete.hours"
    case profileCompleteGrade                = "profile.complete.grade"

    // MARK: B07 Profile edit
    case profileEditTitle          = "profile.edit.title"
    case profileEditName           = "profile.edit.name"
    case profileEditNameHint       = "profile.edit.nameHint"
    case profileEditNameError      = "profile.edit.nameError"
    case profileEditSave           = "profile.edit.save"
    case profileEditSaving         = "profile.edit.saving"
    case profileEditAvatarNote     = "profile.edit.avatarNote"
    case profileEditDiscardTitle   = "profile.edit.discardTitle"
    case profileEditDiscardMessage = "profile.edit.discardMessage"
    case profileEditDiscard        = "profile.edit.discard"
    case profileEditKeepEditing    = "profile.edit.keepEditing"

    // MARK: B06 Profile view
    case profileViewTitle           = "profile.view.title"
    case profileViewStudiesHeading  = "profile.view.studiesHeading"
    case profileViewPlanHeading     = "profile.view.planHeading"
    case profileViewProgressTitle   = "profile.view.progressTitle"
    case profileViewProgressBody    = "profile.view.progressBody"

    // MARK: F02 Material library
    case libraryTitle             = "library.title"
    case librarySearchPlaceholder = "library.searchPlaceholder"
    case libraryEmptyTitle        = "library.emptyTitle"
    case libraryEmptyBody         = "library.emptyBody"
    case libraryNoMatchesTitle    = "library.noMatchesTitle"
    case libraryNoMatchesBody     = "library.noMatchesBody"

    /// Where a material came from, one name per `MaterialSource`.
    case materialSourcePdf        = "material.source.pdf"
    case materialSourceImage      = "material.source.image"
    case materialSourceScan       = "material.source.scan"
    case materialSourceLink       = "material.source.link"
    case materialSourceText       = "material.source.text"

    // MARK: F02 Import
    case importTitle              = "import.title"
    case importSourceTextTitle    = "import.sourceText.title"
    case importSourceTextDetail   = "import.sourceText.detail"
    case importSourcePdfTitle     = "import.sourcePdf.title"
    case importSourcePdfDetail    = "import.sourcePdf.detail"
    case importNameLabel          = "import.nameLabel"
    case importNamePlaceholder    = "import.namePlaceholder"
    case importTextLabel          = "import.textLabel"
    case importTextHint           = "import.textHint"
    case importTagsLabel          = "import.tagsLabel"
    case importTagsHint           = "import.tagsHint"
    case importSubmit             = "import.submit"
    case importSubmitting         = "import.submitting"
    case importErrorName          = "import.error.name"
    case importErrorText          = "import.error.text"
    case importErrorUnreadable    = "import.error.unreadable"
    case importErrorNoText        = "import.error.noText"
    case importDuplicateTitle     = "import.duplicate.title"
    case importDuplicateBody      = "import.duplicate.body"
    case importDuplicateReplace   = "import.duplicate.replace"
    case importDuplicateKeepBoth  = "import.duplicate.keepBoth"

    // MARK: F02 Cloud media
    /// Shown when a source file is too large to send.
    ///
    /// Its own string rather than a generic failure because the student CAN act on it: a
    /// smaller file, or a text import instead. The limit is interpolated by the caller.
    case mediaErrorTooLarge       = "media.error.tooLarge"

    // MARK: F03 Summary
    case summaryTitle            = "summary.title"
    case summaryLengthLabel      = "summary.lengthLabel"
    case summaryLengthShort      = "summary.length.short"
    case summaryLengthStandard   = "summary.length.standard"
    case summaryLengthExamReady  = "summary.length.examReady"
    case summaryStyleLabel       = "summary.styleLabel"
    case summaryStyleBullets     = "summary.style.bullets"
    case summaryStyleNarrative   = "summary.style.narrative"
    case summaryStyleCornell     = "summary.style.cornell"
    case summaryLanguageLabel    = "summary.languageLabel"
    case summaryLanguageEnglish  = "summary.language.english"
    case summaryFocusLabel       = "summary.focusLabel"
    case summaryFocusPlaceholder = "summary.focusPlaceholder"
    case summaryGenerate         = "summary.generate"
    case summaryGeneratingTitle  = "summary.generating.title"
    case summaryGeneratingBody   = "summary.generating.body"
    case summaryTldrHeading      = "summary.tldrHeading"
    case summaryKeyPointsHeading = "summary.keyPointsHeading"
    case summaryGlossaryHeading  = "summary.glossaryHeading"
    case summarySave             = "summary.save"
    case summarySaving           = "summary.saving"
    case summarySavedTitle       = "summary.savedTitle"
    case summarySavedBody        = "summary.savedBody"
    case summarySource           = "summary.source"
    case summaryConfidenceHigh   = "summary.confidence.high"
    case summaryConfidenceMedium = "summary.confidence.medium"
    case summaryConfidenceLow    = "summary.confidence.low"
    case summaryEngineOnDevice   = "summary.engine.onDevice"
    case summaryEngineFirebaseAI = "summary.engine.firebaseAI"
    case summaryEngineCloudFunction = "summary.engine.cloudFunction"

    /// The library's per-material "generate a summary" affordance.
    case librarySummarise        = "library.summarise"

    /// The library's per-material "make flashcards" affordance.
    case libraryMakeCards        = "library.makeCards"

    // MARK: F04 Decks
    case deckTitle           = "deck.title"
    case deckNewDeck         = "deck.newDeck"
    case deckEmptyTitle      = "deck.emptyTitle"
    case deckEmptyBody       = "deck.emptyBody"
    case deckStudyNow        = "deck.studyNow"
    case deckCardsHeading    = "deck.cardsHeading"
    case deckDueLabel        = "deck.dueLabel"
    case deckNewLabel        = "deck.newLabel"
    case deckLearningLabel   = "deck.learningLabel"
    case deckMasteredLabel   = "deck.masteredLabel"

    // MARK: F04 Flashcards
    case flashcardGenerateTitle             = "flashcard.generateTitle"
    case flashcardSourceLabel               = "flashcard.sourceLabel"
    case flashcardSourcePrompt              = "flashcard.sourcePrompt"
    case flashcardCountLabel                = "flashcard.countLabel"
    case flashcardDifficultyLabel           = "flashcard.difficultyLabel"
    case flashcardDifficultyRecall          = "flashcard.difficulty.recall"
    case flashcardDifficultyUnderstanding   = "flashcard.difficulty.understanding"
    case flashcardDifficultyMixed           = "flashcard.difficulty.mixed"
    case flashcardTypeLabel                 = "flashcard.typeLabel"
    case flashcardTypeQa                    = "flashcard.type.qa"
    case flashcardTypeCloze                 = "flashcard.type.cloze"
    case flashcardTypeImageOcclusion        = "flashcard.type.imageOcclusion"
    case flashcardTypeReversible            = "flashcard.type.reversible"
    case flashcardGenerate                  = "flashcard.generate"
    case flashcardGeneratingTitle           = "flashcard.generating.title"
    case flashcardGeneratingBody            = "flashcard.generating.body"
    case flashcardReviewHeading             = "flashcard.reviewHeading"
    case flashcardDeckNameLabel             = "flashcard.deckNameLabel"
    case flashcardSaveDeck                  = "flashcard.saveDeck"
    case flashcardSavingDeck                = "flashcard.savingDeck"
    case flashcardSavedTitle                = "flashcard.savedTitle"
    case flashcardSavedBody                 = "flashcard.savedBody"
    case flashcardSource                    = "flashcard.source"
    case flashcardReviewTitle               = "flashcard.reviewTitle"
    case flashcardProgress                  = "flashcard.progress"
    case flashcardTapToReveal               = "flashcard.tapToReveal"
    case flashcardRatingAgain               = "flashcard.rating.again"
    case flashcardRatingHard                = "flashcard.rating.hard"
    case flashcardRatingGood                = "flashcard.rating.good"
    case flashcardRatingEasy                = "flashcard.rating.easy"
    case flashcardIntervalAgain             = "flashcard.interval.again"
    case flashcardIntervalDays              = "flashcard.interval.days"
    case flashcardIntervalMonths            = "flashcard.interval.months"
    case flashcardSessionTitle              = "flashcard.sessionTitle"
    case flashcardSessionReviewed           = "flashcard.sessionReviewed"
    case flashcardSessionAccuracy           = "flashcard.sessionAccuracy"
    case flashcardSessionDone               = "flashcard.sessionDone"
    case flashcardSessionKeepGoing          = "flashcard.sessionKeepGoing"
    case flashcardEmptyTitle                = "flashcard.emptyTitle"
    case flashcardEmptyBody                 = "flashcard.emptyBody"

    // MARK: F05 Quizzes
    case quizTitle              = "quiz.title"
    case quizNewQuiz            = "quiz.newQuiz"
    case quizEmptyTitle         = "quiz.emptyTitle"
    case quizEmptyBody          = "quiz.emptyBody"
    case quizRetake             = "quiz.retake"
    case quizGenerateTitle      = "quiz.generateTitle"
    case quizSourceLabel        = "quiz.sourceLabel"
    case quizSourcePrompt       = "quiz.sourcePrompt"
    case quizTypeLabel          = "quiz.typeLabel"
    case quizTypeMultipleChoice = "quiz.type.multipleChoice"
    case quizTypeTrueFalse      = "quiz.type.trueFalse"
    case quizTypeShortAnswer    = "quiz.type.shortAnswer"
    case quizTypeMixed          = "quiz.type.mixed"
    case quizCountLabel         = "quiz.countLabel"
    case quizGenerate           = "quiz.generate"
    case quizGeneratingTitle    = "quiz.generating.title"
    case quizGeneratingBody     = "quiz.generating.body"
    case quizReviewHeading      = "quiz.reviewHeading"
    case quizNameLabel          = "quiz.nameLabel"
    case quizSave               = "quiz.save"
    case quizSaving             = "quiz.saving"
    case quizSavedTitle         = "quiz.savedTitle"
    case quizSavedBody          = "quiz.savedBody"
    case quizSource             = "quiz.source"
    case quizTakeTitle          = "quiz.takeTitle"
    case quizProgress           = "quiz.progress"
    case quizCorrect            = "quiz.correct"
    case quizIncorrect          = "quiz.incorrect"
    case quizExplanation        = "quiz.explanation"
    case quizScorecardTitle     = "quiz.scorecardTitle"
    case quizScore              = "quiz.score"
    case quizTopicHeading       = "quiz.topicHeading"
    case quizReviewAnswers      = "quiz.reviewAnswers"
    case quizYourAnswer         = "quiz.yourAnswer"
    case quizCorrectAnswer      = "quiz.correctAnswer"

    // MARK: F05 quiz timer, flagging and submit
    case quizTimerLabel         = "quiz.timerLabel"
    case quizTimerToggle        = "quiz.timerToggle"
    case quizMinutes            = "quiz.minutes"
    case quizSubmit             = "quiz.submit"
    case quizSubmitConfirmTitle = "quiz.submitConfirm.title"
    case quizSubmitConfirmBody  = "quiz.submitConfirm.body"
    case quizFlag               = "quiz.flag"
    case quizUnflag             = "quiz.unflag"
    case quizTimeRemaining      = "quiz.timeRemaining"

    // MARK: F06 Study plan
    case planTitle           = "plan.title"
    case planNewPlan         = "plan.newPlan"
    case planEmptyTitle      = "plan.emptyTitle"
    case planEmptyBody       = "plan.emptyBody"
    case planStepIndicator   = "plan.stepIndicator"
    case planSubjectsHeading = "plan.subjectsHeading"
    case planSubjectPlaceholder = "plan.subjectPlaceholder"
    case planAddSubject      = "plan.addSubject"
    case planAvailabilityHeading = "plan.availabilityHeading"

    // Step 2 of the wizard asks WHEN the student can study (F06 · G02): the days, and ONE part
    // of the day — or a custom window — that applies to all of them.
    //
    // `%@` on the part heading is the day list, already joined ("Sat, Sun and Mon"); the four
    // summary keys below carry `%d`/`%@`/`%d` — day count, the part's name, hours a week — and
    // `%@, %@ - %@` — day list, start time, end time. `plan.availabilityDayJoiner` is the
    // conjunction, in the catalogue rather than in code, because "A, B and C" is prose and
    // Arabic joins the same list with a different word.
    case planAvailabilityTitle          = "plan.availabilityTitle"
    case planAvailabilitySubtitle       = "plan.availabilitySubtitle"
    case planAvailabilityPartHeading    = "plan.availabilityPartHeading"
    case planAvailabilityPartMorning    = "plan.availabilityPart.morning"
    case planAvailabilityPartAfternoon  = "plan.availabilityPart.afternoon"
    case planAvailabilityPartEvening    = "plan.availabilityPart.evening"
    case planAvailabilityPartLate       = "plan.availabilityPart.late"
    case planAvailabilityCustomHours    = "plan.availabilityCustomHours"
    case planAvailabilityCustomStart    = "plan.availabilityCustomStart"
    case planAvailabilityCustomDuration = "plan.availabilityCustomDuration"
    case planAvailabilityCustomInvalid  = "plan.availabilityCustomInvalid"
    case planAvailabilityNoDays         = "plan.availabilityNoDays"
    /// The heading while NO day is chosen: an instruction ("pick a day first") rather than the
    /// parenthetical "(applies to no days)", which described the state without naming the fix.
    case planAvailabilityPartHeadingNoDays = "plan.availabilityPartHeadingNoDays"
    case planAvailabilityDayJoiner      = "plan.availabilityDayJoiner"
    case planAvailabilitySummary        = "plan.availabilitySummary"
    case planAvailabilitySummaryOne     = "plan.availabilitySummaryOne"
    case planAvailabilityWindow         = "plan.availabilityWindow"
    case planDeadlineHeading = "plan.deadlineHeading"
    // The per-course exam-date rows on the wizard's deadline step (F06). They exist so that the
    // row's heading says what the rows are, and so the date control can be told apart from the
    // toggle above it, both were labelled with the subject alone, which reads as the same
    // control twice. Adding the keys is M1's lane (`Core/Localisation/` and `Resources/`); using
    // them is a two-line change in `Features/StudyPlan/StudyPlanWizardView.swift`, which is M3's.
    case planExamDatesHeading = "plan.examDatesHeading"
    case planExamDateLabel    = "plan.examDateLabel"
    case planNoDeadline      = "plan.noDeadline"
    case planIntensityHeading = "plan.intensityHeading"
    case planIntensityLight  = "plan.intensity.light"
    case planIntensityBalanced = "plan.intensity.balanced"
    case planIntensityIntensive = "plan.intensity.intensive"
    case planGenerate        = "plan.generate"
    case planReplan          = "plan.replan"
    case planReplanExplain = "plan.replan.explain"
    case planReplanDoneTitle = "plan.replan.doneTitle"
    case planReplanDoneBody = "plan.replan.doneBody"
    case planWeekProgress = "plan.week.progress"
    case planWeekStartsAt = "plan.week.startsAt"
    case planRowDetail = "plan.row.detail"
    case planMarkDone        = "plan.markDone"
    case planSkip            = "plan.skip"
    case planWeekHeading     = "plan.weekHeading"
    /// The first of the Study plan screen's two tabs; the second is `calendarTitle`.
    case planTabWeek         = "plan.tab.week"
    /// The row a day with nothing planned gets on the week screen — one word, no sentence.
    case planWeekFree        = "plan.week.free"
    /// "Step 2 of 4. Tap the days, then choose when." — the line under the step bar.
    case planAvailabilityStepHint = "plan.availabilityStepHint"
    /// The conflict card's headline: "%d conflicts", and the singular the catalogue needs for 1.
    case planConflictTitle    = "plan.conflict.title"
    case planConflictTitleOne = "plan.conflict.titleOne"
    /// "Tue 17:00-19:00 overlaps Algorithms. Move it or keep it anyway." — `%@` day+range, `%@`
    /// the class block's title.
    case planConflictLine     = "plan.conflict.line"
    /// The Blocks screen ("Plan your day") — title, form labels and its own validation sentences.
    case planBlocksTitle         = "plan.blocks.title"
    case planBlocksAddBlock      = "plan.blocks.addBlock"
    case planBlocksFrom          = "plan.blocks.from"
    case planBlocksTo            = "plan.blocks.to"
    case planBlocksSubject       = "plan.blocks.subject"
    case planBlocksTask          = "plan.blocks.task"
    case planBlocksKind          = "plan.blocks.kind"
    case planBlocksKindStudy     = "plan.blocks.kind.study"
    case planBlocksKindClass     = "plan.blocks.kind.class"
    case planBlocksEmpty         = "plan.blocks.empty"
    case planBlocksMissingSubject = "plan.blocks.missingSubject"
    case planBlocksEndBeforeStart = "plan.blocks.endBeforeStart"
    case planBlocksOutsideDay    = "plan.blocks.outsideDay"
    case planBlocksTooShort      = "plan.blocks.tooShort"
    case planBlocksOverlaps      = "plan.blocks.overlaps"
    case planBlocksDeleteTitle   = "plan.blocks.delete.title"
    case planBlocksDeleteBody    = "plan.blocks.delete.body"
    /// The shortfall card's own explanation. It replaced the wizard's, which offered to
    /// "continue with a partial plan" — an action the read-only week screen cannot offer.
    case planShortfallBody   = "plan.shortfall.body"
    /// The window the week is laid out inside, printed under the week heading: "Study window
    /// 17:00 - 21:00". `%@` is a pre-formatted range — `AvailabilityWindow.rangeText`, or a single
    /// start time for a plan written before the width existed, which has no end to name.
    case planWeekStudyWindow = "plan.week.studyWindow"
    /// The week screen's capacity card when the chosen availability holds every session it asked
    /// for. The shortfall state reuses `plan.availabilityInsufficient.*` and the two duration
    /// rows below, which existed and had no caller before this card.
    case planWeekCapacityFitsTitle = "plan.week.capacityFits.title"
    case planWeekCapacityFitsBody  = "plan.week.capacityFits.body"

    // MARK: F06 week view (G06 redesign)
    // The screen's five blocks, top to bottom: the week's hours, the exam card, the NEXT card, the
    // Sat–Fri chips and the selected day's rows. Every figure is PRE-FORMATTED (a `Duration` string
    // like "9h"), never an `Int` — a `%d` where the catalogue expects `%@` would be a runtime crash
    // rather than a compile error, which `check-strings.py` exists to prevent.
    /// "9h of 12h done" — the header's figure over the current Saturday–Friday week.
    case planWeekHoursDone   = "plan.week.hoursDone"
    /// "%1$@ %2$@" — an exam's name ("Algorithms exam") and how far away it is ("in 5 days").
    case planExamCardTitle   = "plan.examCard.title"
    case planExamCardHours   = "plan.examCard.hours"
    /// "NEXT · TODAY 19:00" — the eyebrow above the next session's subject.
    case planNextEyebrow     = "plan.next.eyebrow"
    case planNextStart       = "plan.next.start"
    case planNextContinue    = "plan.next.continue"
    /// A chip whose sessions are all finished: "✓ 2". `%lld` is the number of sessions.
    case planWeekDayDone     = "plan.week.dayDone"
    /// A chip with nothing planned: one dash, because there is no figure to print.
    case planWeekDayNone     = "plan.week.dayNone"
    /// The day row's word for a session still ahead. Deliberately not "Not started": on this list
    /// the session has not gone wrong, it simply has not happened yet.
    case planWeekStatusPlanned = "plan.week.status.planned"
    /// The two headings for the days kept outside this week — later ones, and earlier ones.
    case planComingUp        = "plan.comingUp"
    case planEarlier         = "plan.earlier"
    case planNoSessions      = "plan.noSessions"
    case planMinutes         = "plan.minutes"

    // MARK: F06 session detail (G08)
    case planSessionDetail   = "plan.sessionDetail"
    case planDuration        = "plan.duration"
    case planScheduledFor    = "plan.scheduledFor"
    /// The planned finish, right under `Scheduled` — what the start plus the estimate comes to.
    case planEnds            = "plan.ends"
    case planStatusLabel     = "plan.statusLabel"
    case planStatusPending   = "plan.status.pending"
    case planStatusCompleted = "plan.status.completed"
    case planStatusSkipped   = "plan.status.skipped"
    /// The status of a session whose end has passed without it ever being started. A DERIVED state,
    /// never stored: `StudySession.derivedStatus(at:)` decides it, so one session cannot be "missed"
    /// on one screen and "not started" on another.
    case planStatusMissed    = "plan.status.missed"
    /// The live countdown a RUNNING session shows (boards 15/16): the caption under the ring, its
    /// final-minute and time-up states, and the ring's announcement.
    ///
    /// `%d` in `leftOf` is the session's PLANNED minutes — the whole length the plan gave it (board
    /// 15: "left of 45 min" under a ring reading 38:12), never the minutes still to come. `%@` in
    /// `accessibility` is a PRE-FORMATTED unit string ("12 minutes", from a `Duration`), never an
    /// `Int` — `%d` there would be a runtime crash rather than a compile error, which is why
    /// `check-strings.py` enforces the placeholder types.
    case planCountdownLeftOf        = "plan.countdown.leftOf"
    case planCountdownFinalMinute   = "plan.countdown.finalMinute"
    case planCountdownTimeUp        = "plan.countdown.timeUp"
    case planCountdownAccessibility = "plan.countdown.accessibility"

    // MARK: F06 final-minute card
    // What happens if the student does NOTHING in the last minute of a running session: the window
    // closes, the app looks for study activity inside it, and a session with none stays open. Said
    // while there is still time to act on it.
    //
    // `%@` in `body` is the session's end time, PRE-FORMATTED by the sheet's `timeText` — never an
    // `Int`, because a `%d` here would be a runtime crash rather than a compile error
    // (`check-strings.py` enforces the placeholder kinds).
    case planFinalMinuteTitle       = "plan.finalMinute.title"
    case planFinalMinuteBody        = "plan.finalMinute.body"
    /// The secondary button that only closes the sheet. It changes nothing about the session.
    case planFinalMinuteKeepGoing   = "plan.finalMinute.keepGoing"

    // MARK: F06 session-end notifications (stage 6)
    // The two banners a RUNNING session owns: "1 minute left" at end − 60 s and "Time is up" at
    // end. Their TITLE is the session's subject (the same choice the 30-minute reminder makes), so
    // neither body interpolates anything — no placeholder, no argument, nothing that can crash.
    //
    // Distinct from `planCountdownFinalMinute` / `planCountdownTimeUp` above on purpose: those two
    // are the sheet's ring captions, and a banner shown outside the app may say more than a caption
    // under a countdown ("…Wrap up what you're doing") without the sheet having to.
    case notificationSessionEndingBody = "notification.sessionEndingBody"
    case notificationSessionTimeUpBody = "notification.sessionTimeUpBody"
    case planStarted         = "plan.started"
    case planInProgress      = "plan.inProgress"
    case planStartNow        = "plan.startNow"
    case planReschedule      = "plan.reschedule"
    /// The primary action that REPLACES `Start now` once a session is under way, and the two rows a
    /// finished session adds. `plan.sessionRunning` takes the clock time and the elapsed minutes
    /// (`%@`, `%d`); `Finished` and `Actual` are labels whose values are the time and `plan.minutes`.
    case planFinishSession   = "plan.finishSession"
    case planSessionRunning  = "plan.sessionRunning"
    case planSessionFinished = "plan.sessionFinished"
    case planSessionActual   = "plan.sessionActual"
    /// Boards 17 and 18 — the celebration a finish earns, and the explanation a missed session gets.
    ///
    /// Board 17's studied figure is a LABEL plus the duration as its value (`planOutcomeTimeStudied`
    /// + the same `plan.minutes` value every other duration uses), so this block no longer carries a
    /// "%@ spent" template. The missed body takes TWO pre-formatted strings — the session's subject
    /// and the end time from the same formatter the `Ends` row uses — never an `Int`, because a `%d`
    /// here would be a runtime crash rather than a compile error.
    case planOutcomeCompleteTitle    = "plan.outcome.completeTitle"
    /// The one line the celebration ALWAYS prints: what the finish added to Progress — the session's
    /// planned minutes — with `%@` the pre-formatted duration.
    case planOutcomeAddedToProgress  = "plan.outcome.addedToProgress"
    case planOutcomeBackToPlan       = "plan.outcome.backToPlan"
    case planOutcomeMissedTitle      = "plan.outcome.missedTitle"
    case planOutcomeMissedBody       = "plan.outcome.missedBody"
    case planOutcomeTryAgain         = "plan.outcome.tryAgain"
    case planOutcomeSkipThisSession  = "plan.outcome.skipThisSession"
    /// The chip a session carries when the app — not the student — recorded its finish from study
    /// activity inside the session's own window (stage 5a). Provenance, not a celebration.
    case planRecordedAutomatically   = "plan.recordedAutomatically"

    // MARK: F06 session sheet — reminders, the running note, and the studied figure
    /// The "Reminders" section on the session sheet: the moments the reminder rules would actually
    /// schedule for THIS session, each with its real fire time.
    ///
    /// The two moment labels reuse the countdown keys (`plan.countdown.finalMinute` = "1 minute
    /// left", `plan.countdown.timeUp` = "Time is up"), because a banner is the same moment whichever
    /// screen names it — a second pair of strings would be a second place to fix a typo. Only the
    /// reminder's own label is new, and it names the MOMENT rather than the lead, so the row reads
    /// "Before start · 20:30" while the lead itself stays in `reminderLead`.
    case planRemindersHeading        = "plan.reminders.heading"
    case planRemindersBeforeStart    = "plan.reminders.beforeStart"

    // MARK: F06 exam and project dates
    case notificationExamWeekBody     = "notification.examWeekBody"
    case notificationProjectDueTitle  = "notification.projectDueTitle"
    case notificationProjectDueBody   = "notification.projectDueBody"
    case planDatesHeading             = "plan.dates.heading"
    case planDatesExam                = "plan.dates.exam"
    case planDatesProject             = "plan.dates.project"
    case planDatesToday               = "plan.dates.today"
    case planDatesTomorrow            = "plan.dates.tomorrow"
    case planDatesInDays              = "plan.dates.inDays"
    case planDatesWhen                = "plan.dates.when"
    case planDatesExamReminder        = "plan.dates.examReminder"
    case planDatesProjectReminder     = "plan.dates.projectReminder"
    case planDatesReminderPassed      = "plan.dates.reminderPassed"
    case planDatesRemindersOff        = "plan.dates.remindersOff"
    case planDatesExamHeading         = "plan.dates.examHeading"
    case planDatesExamHint            = "plan.dates.examHint"
    case planDatesProjectHint         = "plan.dates.projectHint"

    // MARK: F06 calendar
    case calendarTitle                  = "calendar.title"
    case calendarAdd                    = "calendar.add"
    case calendarPreviousMonth          = "calendar.previousMonth"
    case calendarNextMonth              = "calendar.nextMonth"
    case calendarFilterAll              = "calendar.filter.all"
    case calendarClasses                = "calendar.section.classes"
    case calendarExams                  = "calendar.section.exams"
    case calendarAssignments            = "calendar.section.assignments"
    case calendarProjects               = "calendar.section.projects"
    case calendarOther                  = "calendar.section.other"
    case calendarTypeClass              = "calendar.type.class"
    case calendarTypeExam               = "calendar.type.exam"
    case calendarTypeAssignment         = "calendar.type.assignment"
    case calendarTypeProject            = "calendar.type.project"
    case calendarTypeOther              = "calendar.type.other"
    case calendarHintStart              = "calendar.hint.start"
    case calendarHintExam               = "calendar.hint.exam"
    case calendarHintAssignment         = "calendar.hint.assignment"
    case calendarHintProject            = "calendar.hint.project"
    case calendarEmpty                  = "calendar.empty"
    case calendarFromPlan               = "calendar.fromPlan"
    case calendarFieldType              = "calendar.field.type"
    case calendarFieldTitle             = "calendar.field.title"
    case calendarFieldCourse            = "calendar.field.course"
    case calendarFieldDate              = "calendar.field.date"
    case calendarWeekly                 = "calendar.weekly"
    case calendarSave                   = "calendar.save"
    case calendarReminderAt             = "calendar.reminderAt"
    case calendarNotificationStarts     = "calendar.notification.starts"
    case calendarNotificationAssignment = "calendar.notification.assignment"
    /// The trash button asks before it deletes, because the row leaves the calendar. The weekly
    /// sentence exists because deleting a class takes every one of its lessons with it.
    case calendarDeleteTitle            = "calendar.delete.title"
    case calendarDeleteMessage          = "calendar.delete.message"
    case calendarDeleteWeeklyMessage    = "calendar.delete.weeklyMessage"

    // MARK: F06 the study plan on the calendar
    // The section that shows what the PLAN itself puts on a day — its sessions and its weekly
    // blocks. Read-only by design: every row says where it is changed, because the plan owns it and
    // the calendar only displays it.
    case calendarStudyPlan              = "calendar.studyPlan"
    case calendarStudyPlanEmpty         = "calendar.studyPlan.empty"
    case calendarStudyPlanChangedInPlan = "calendar.studyPlan.changedInPlan"
    /// The fourth state of a session row. Done, skipped and missed reuse the calendar's own words;
    /// "Upcoming" is its own string because "Not started" is the Study plan screen's phrasing.
    case calendarStudyPlanUpcoming      = "calendar.studyPlan.upcoming"

    // MARK: F06 calendar recording
    case calendarMarkDone              = "calendar.action.done"
    case calendarMarkSkip              = "calendar.action.skip"
    case calendarUndo                  = "calendar.action.undo"
    case calendarStatusDone            = "calendar.status.done"
    case calendarStatusSkipped         = "calendar.status.skipped"
    /// A row whose moment has gone by with nothing recorded. It replaces the older day-only
    /// "Overdue" word: 09:00 is missed at 09:01, not at midnight.
    case calendarStatusMissed          = "calendar.status.missed"
    case calendarHomeTitle             = "calendar.home.title"
    case calendarHomeEmpty             = "calendar.home.empty"
    case calendarRecordHeading         = "calendar.record.heading"
    /// What the record card counts: the study plan's sessions and the calendar's items, together.
    case calendarRecordCaption         = "calendar.record.caption"
    case calendarRecordDone            = "calendar.record.done"
    case calendarRecordSkipped         = "calendar.record.skipped"
    case calendarRecordMissed          = "calendar.record.missed"
    case calendarRecordHistory         = "calendar.record.history"
    case calendarRecordEmpty           = "calendar.record.empty"
    /// Two actions that exist only in the history: an Undo leaves the record card, and a Delete
    /// leaves the calendar, but both remain part of what the student did.
    case calendarHistoryUndone         = "calendar.history.undone"
    case calendarHistoryDeleted        = "calendar.history.deleted"
    /// The note a RUNNING session carries: the app watches the session's window, so a student who
    /// forgets to tap Mark done is still recorded.
    case planSessionActivityNote     = "plan.sessionActivityNote"
    /// Board 17's studied figure — the LABEL. The duration is the row's value.
    case planOutcomeTimeStudied      = "plan.outcome.timeStudied"
    // The availability warning shown on the wizard's availability step (F06) when the time the
    // student selected cannot fit every requested session. Adding the keys is M1's lane
    // (`Core/Localisation/` and `Resources/`); rendering them is M3's, in `Features/StudyPlan/`.
    // `%@` on the two duration keys is a pre-formatted string, never an `Int`, `%d` would be a
    // runtime crash, not a compile error (check-strings.py enforces the type match).
    case planAvailabilityInsufficientTitle = "plan.availabilityInsufficient.title"
    case planAvailabilityInsufficientBody  = "plan.availabilityInsufficient.body"
    case planRequestedDuration   = "plan.requestedDuration"
    case planSchedulableDuration = "plan.schedulableDuration"
    case planEditAvailability    = "plan.editAvailability"
    case planAcceptPartialPlan   = "plan.acceptPartialPlan"
    case planSubjectNoSessions   = "plan.subjectNoSessions"
    case planNoSessionsSchedulable = "plan.noSessionsSchedulable"

    // MARK: F07 Progress
    case progressTitle          = "progress.title"
    case progressEmptyTitle     = "progress.emptyTitle"
    case progressEmptyBody      = "progress.emptyBody"
    case progressMastery        = "progress.mastery"
    case progressStreak         = "progress.streak"
    case progressHoursThisWeek  = "progress.hoursThisWeek"
    /// The contribution list: what the student made, by month then course.
    case progressContributions      = "progress.contributions"
    case progressContributionsEmpty = "progress.contributionsEmpty"
    /// The bucket an artefact lands in when nothing recorded which course it belongs to.
    case progressNoCourse           = "progress.noCourse"
    /// "Forgotten 4 times" — the only failure figure the stored SM-2 state supports for a deck.
    case progressForgottenCount     = "progress.forgottenCount"
    /// "%1$d correct · %2$d wrong" — one quiz topic's split.
    case progressTopicCorrectWrong  = "progress.topicCorrectWrong"
    /// The two per-artefact breakdowns inside "My work".
    case progressQuizTopics        = "progress.quizTopics"
    /// What the quiz-topics list says when the student has sat no quiz at all. Its own sentence
    /// rather than the panel's generic empty line: the heading names quizzes, so the note must too.
    case progressQuizTopicsEmpty   = "progress.quizTopicsEmpty"
    case progressDeckForgotten     = "progress.deckForgotten"
    /// "My work": the screen's one-line instruction, the three filter cards, and the sentence a
    /// chosen filter shows when it holds nothing.
    case progressMyWorkSubtitle    = "progress.myWorkSubtitle"
    case progressWorkSummaries     = "progress.work.summaries"
    case progressWorkDecks         = "progress.work.decks"
    case progressWorkQuizAttempts  = "progress.work.quizAttempts"
    case progressMyWorkFilterEmpty = "progress.myWork.filterEmpty"
    /// "3 of 4 correct" — one quiz topic's result, stated as a score rather than as a split.
    case progressQuizCorrectOfTotal = "progress.quizCorrectOfTotal"
    case progressHoursValue     = "progress.hoursValue"
    case progressWeeklyHeading  = "progress.weeklyHeading"
    case progressGoalHeading    = "progress.goalHeading"
    /// "45m of 5 hours". The count form; a goal of exactly ONE hour needs the singular, which English
    /// `%d hours` cannot say, and lands on `progressGoalCaptionOne` instead.
    case progressGoalCaption    = "progress.goalCaption"
    case progressGoalCaptionOne = "progress.goalCaptionOne"
    /// The encouraging line under the goal caption. The student set this goal, so the app only says
    /// where they are against it — a week with nothing studied yet gets "you set the pace" rather
    /// than a scolding. `%@` in `progress` is the PRE-FORMATTED time left ("4h 15m"), never an `Int`.
    case progressGoalMessageStart    = "progress.goalMessage.start"
    case progressGoalMessageProgress = "progress.goalMessage.progress"
    case progressGoalMessageReached  = "progress.goalMessage.reached"
    /// The secondary note for a plan that schedules FEWER hours a week than the goal. Two `%d`s: the
    /// plan's hours, then the goal's. A fact to mention, never a warning.
    case progressGoalPlanNote        = "progress.goalPlanNote"
    case progressSubjectsHeading = "progress.subjectsHeading"
    case progressNoSubjects     = "progress.noSubjects"
    case progressNoSessions     = "progress.noSessions"
    case progressRadarTitle     = "progress.radarTitle"
    case progressRadarEmpty     = "progress.radarEmpty"
    case progressWeakTopicsHeading = "progress.weakTopicsHeading"
    case progressNoWeakTopics   = "progress.noWeakTopics"
    /// F13 — the stars card on the dashboard: its heading, and the three figures it shows. The link
    /// row reuses the stars screen's own title, so it is not duplicated here.
    case progressStarsTitle     = "progress.starsTitle"
    case progressStarsBalance   = "progress.starsBalance"
    case progressStarsEarnedThisMonth = "progress.starsEarnedThisMonth"
    case progressStarsPending   = "progress.starsPending"
    case progressMasteryValue   = "progress.masteryValue"
    case progressStreakValue    = "progress.streakValue"
    case progressQuizzesTaken   = "progress.quizzesTaken"
    case progressCardsMastered  = "progress.cardsMastered"
    /// The flashcards stat tile's caption: "3 of 10 cards". The word is IN the value, so the tile
    /// reads as a quantity rather than as a bare ratio under a percentage.
    case progressCardsValue     = "progress.cardsValue"
    case progressCardsMasteredValue = "progress.cardsMasteredValue"
    case progressCardsDueValue  = "progress.cardsDueValue"

    /// A study duration, stated to the minute: an exact number of hours ("2h"), under an hour
    /// ("45m"), and both parts together ("1h 30m"). The unit words are copy, so they live in the
    /// catalogue rather than in `StudyDuration`'s `String(format:)`.
    case progressDurationHours        = "progress.durationHours"
    case progressDurationMinutes      = "progress.durationMinutes"
    case progressDurationHoursMinutes = "progress.durationHoursMinutes"

    // The plan card: the ring, its four status counts, the adherence note and the no-plan state.
    case progressPlanDoneRing   = "progress.planDoneRing"
    case progressPlanDone       = "progress.planDone"
    case progressPlanSkipped    = "progress.planSkipped"
    case progressPlanMissed     = "progress.planMissed"
    case progressPlanUpcoming   = "progress.planUpcoming"
    case progressAdherenceNote  = "progress.adherenceNote"
    case progressNoPlanData     = "progress.noPlanData"
    case progressNoPlanBody     = "progress.noPlanBody"
    case progressNotAvailable   = "progress.notAvailable"
    case progressOpenStudyPlan  = "progress.openStudyPlan"

    // The subject row's four-count split: the same four buckets as the plan ring, per subject.
    case progressSubjectBreakdown = "progress.subjectBreakdown"

    // The Study tools section: its name, the quiz tiles and the two tool rows.
    case progressTabStudyTools      = "progress.tabStudyTools"
    /// The one sentence the quiz card shows when the student has taken no quiz at all, in place of
    /// three tiles reading "Not available".
    case progressNoQuizzes          = "progress.noQuizzes"
    case progressStudyTaken         = "progress.studyTaken"
    case progressStudyAccuracy      = "progress.studyAccuracy"
    // The quiz best / last-3 scores, and the spaced-repetition schedule under the due count.
    case progressStudyBest          = "progress.studyBest"
    case progressStudyRecent        = "progress.studyRecent"
    case progressSpacedBreakdown    = "progress.spacedBreakdown"
    case progressToolFlashcards     = "progress.toolFlashcards"
    case progressToolSpacedRepetition = "progress.toolSpacedRepetition"

    // The four rows below them. Each is a real count from a store, so none of them needs a
    // "not tracked" state; a zero says "None yet" instead of printing a 0 beside a label, which
    // would read as a poor result rather than as an empty history.
    case progressToolActiveRecall   = "progress.toolActiveRecall"
    case progressToolAISummaries    = "progress.toolAISummaries"
    case progressToolCompanion      = "progress.toolCompanion"
    case progressToolMaterials      = "progress.toolMaterials"
    /// What a row shows when its count is zero, in the same voice as "No quizzes yet".
    case progressToolNoneYet        = "progress.toolNoneYet"
    // The figures themselves.
    case progressRecallValue        = "progress.recallValue"
    case progressRecallForgotten    = "progress.recallForgotten"
    case progressRecallNeverForgotten = "progress.recallNeverForgotten"
    case progressSummariesSavedValue = "progress.summariesSavedValue"
    case progressCompanionAskedValue = "progress.companionAskedValue"
    case progressMaterialsValue      = "progress.materialsValue"
    /// The SINGULAR forms. English cannot say "1 items" or "1 times", and a `%d` key has no way to
    /// agree with its noun, so the counts that can actually reach one get a reading of their own.
    case progressMaterialsValueOne   = "progress.materialsValue.one"
    case progressForgottenCountOne   = "progress.forgottenCount.one"

    // MARK: F07 Study tools — the tool cards
    // Each card states its tool, a headline figure and one short line saying what the figure counts.
    // The Flashcards, Spaced-repetition and Active-recall notes are already composed elsewhere (the
    // mastery, due and lapse strings); these four are the ones no other key provided.
    case progressToolNoteFlashcards  = "progress.toolNoteFlashcards"
    case progressToolNoteSummaries   = "progress.toolNoteSummaries"
    case progressToolNoteCompanion   = "progress.toolNoteCompanion"
    case progressToolNoteMaterials   = "progress.toolNoteMaterials"

    // MARK: F07 Study tools — this week's activity chart
    // The line chart's two axis names (they are announced with the marks), the sentence that replaces
    // the chart when the week holds nothing, and the ONE label VoiceOver reads for the whole plot.
    case progressChartDayAxis        = "progress.chart.dayAxis"
    case progressChartMinutesAxis    = "progress.chart.minutesAxis"
    case progressChartSummary        = "progress.chart.summary"
    case progressWeekNoActivity      = "progress.weekNoActivity"

    // MARK: F07 The dashboard's six section buttons
    // The dashboard keeps the plan card, the three stats and the weekly goal, and sends everything
    // else to a screen of its own. These are the button labels; each screen reuses the section it
    // names, so the label and the screen's title are the same word on purpose.
    case progressGridActivity       = "progress.grid.activity"
    case progressGridSubjects       = "progress.grid.subjects"
    case progressGridMyWork         = "progress.grid.myWork"
    case progressGridStars          = "progress.grid.stars"

    // MARK: F07 Achievements (G12)
    // The badge grid: its title, its empty state, and the caveat that a streak badge can lock again.
    case achievementsTitle          = "progress.achievements.title"
    case achievementsEmpty          = "progress.achievements.empty"
    case achievementsStreakNote     = "progress.achievements.streakNote"

    // The streak card at the top of the grid, and the "N of M earned" line over the badges.
    case achievementsBadgesHeading  = "progress.achievements.badgesHeading"
    case achievementsEarnedCount    = "progress.achievements.earnedCount"
    case achievementsStreakProgress = "progress.achievements.streakProgress"
    case achievementsStreakAllEarned = "progress.achievements.streakAllEarned"

    // A badge card's status, in WORDS as well as in colour and in glyph — status is never colour alone.
    case achievementsEarned         = "progress.achievements.earned"
    case achievementsLocked         = "progress.achievements.locked"
    /// What an unmeasurable badge says instead of a bare "Not available". The only badges with no
    /// measurement are the topic-mastery pair, which read answered quiz questions — so the sentence
    /// names the one act that would measure them rather than stating a fault.
    case achievementsTakeQuizFirst  = "progress.achievements.takeQuizFirst"
    case achievementsProgressValue  = "progress.achievements.progressValue"

    // The six approved badges, in catalogue order. `Achievement` stores these as typed keys, so a
    // badge cannot print a raw key even if a translation is missing.
    case achievementsStreak7Title   = "progress.achievements.streak7.title"
    case achievementsStreak7Detail  = "progress.achievements.streak7.detail"
    case achievementsStreak30Title  = "progress.achievements.streak30.title"
    case achievementsStreak30Detail = "progress.achievements.streak30.detail"
    case achievementsMastery75Title = "progress.achievements.mastery75.title"
    case achievementsMastery75Detail = "progress.achievements.mastery75.detail"
    case achievementsMastery90Title = "progress.achievements.mastery90.title"
    case achievementsMastery90Detail = "progress.achievements.mastery90.detail"
    case achievementsCards50Title   = "progress.achievements.cards50.title"
    case achievementsCards50Detail  = "progress.achievements.cards50.detail"
    case achievementsCards250Title  = "progress.achievements.cards250.title"
    case achievementsCards250Detail = "progress.achievements.cards250.detail"

    // MARK: F07 Export report (G13)
    case progressExportTitle        = "progress.export.title"
    case progressExportPeriod       = "progress.export.period"
    case progressExportMinutes      = "progress.export.minutes"
    case progressExportActiveDays   = "progress.export.activeDays"
    /// The plan figure. Named "Plan completion", never "mastery": it is done / total sessions.
    case progressExportPlanCompletion = "progress.export.planCompletion"
    case progressExportPlanCompletionValue = "progress.export.planCompletionValue"
    /// One subject's row in the report: the sessions it has done, and the minutes they took, e.g.
    /// "1 of 4 sessions · 45 min". Two `%@`s, both pre-formatted — the first by
    /// `progress.export.planCompletionValue`, the second by `progress.export.subjectMinutes`.
    case progressExportSubjectValue = "progress.export.subjectValue"
    /// The minutes half of a subject row: "45 min". Its own key because the durations printed on the
    /// screen are abbreviated ("45m") and a REPORT is read on its own, away from the screen's legend.
    case progressExportSubjectMinutes = "progress.export.subjectMinutes"
    case progressExportRangeLabel   = "progress.export.rangeLabel"
    case progressExportDays         = "progress.export.days"
    case progressExportIncludePlan  = "progress.export.includePlan"
    case progressExportIncludeQuizzes = "progress.export.includeQuizzes"
    case progressExportIncludeCards = "progress.export.includeCards"
    case progressExportShare        = "progress.export.share"
    /// The disclosure that opens the preview's remaining rows. The REPORT is always complete — this
    /// hides rows on the SCREEN only, so the four headline figures are readable at a glance.
    case progressExportShowAllDetails = "progress.export.showAllDetails"

    // The subject-details screen's two date rows.
    case progressSubjectNextSession = "progress.subjectNextSession"
    case progressSubjectLastCompleted = "progress.subjectLastCompleted"

    // The subject-details screen's headline, time row and adherence note.
    case progressSubjectDoneOfTotal = "progress.subjectDoneOfTotal"
    case progressSubjectTimeStudied = "progress.subjectTimeStudied"
    case progressSubjectAdherenceNote = "progress.subjectAdherenceNote"

    // The badge grid's button in the dashboard's section grid, and the "Export report" row beneath it.
    case progressOpenAchievements   = "progress.openAchievements"
    case progressOpenExport         = "progress.openExport"

    // The subject screen's tutor-request section: its heading, its two ways in, and the empty state.
    // There is no tutor backend, so every sentence here says "on this device" rather than "sent".
    case progressTutorRequestsHeading = "progress.tutorRequestsHeading"
    case progressTutorRequestsEmpty   = "progress.tutorRequestsEmpty"
    case progressTutorAsk             = "progress.tutorAsk"
    case progressTutorBookSession     = "progress.tutorBookSession"

    // The two sheets: their titles, the field labels and placeholders, and the booking's date row.
    case progressTutorAskTitle            = "progress.tutorAskTitle"
    case progressTutorSessionTitle        = "progress.tutorSessionTitle"
    case progressTutorQuestionLabel       = "progress.tutorQuestionLabel"
    case progressTutorQuestionPlaceholder = "progress.tutorQuestionPlaceholder"
    case progressTutorSessionDateLabel    = "progress.tutorSessionDateLabel"
    case progressTutorSessionNoteLabel    = "progress.tutorSessionNoteLabel"
    case progressTutorSessionNotePlaceholder = "progress.tutorSessionNotePlaceholder"
    case progressTutorRequestCharacterCount  = "progress.tutorRequestCharacterCount"
    case progressTutorRequestSave             = "progress.tutorRequestSave"
    case progressTutorRequestSaving           = "progress.tutorRequestSaving"
    case progressTutorRequestDeviceNote       = "progress.tutorRequestDeviceNote"

    // The confirmation after a save, the honest status on every row, and the two kind names.
    case progressTutorRequestSaved  = "progress.tutorRequestSaved"
    case progressTutorRequestWaiting = "progress.tutorRequestWaiting"
    case progressTutorRequestKindQuestion = "progress.tutorRequestKindQuestion"
    case progressTutorRequestKindSession  = "progress.tutorRequestKindSession"
    case progressTutorRequestPreferred    = "progress.tutorRequestPreferred"
    case progressTutorRequestCreated      = "progress.tutorRequestCreated"

    // Deleting one, with the confirmation that says what deleting does and does not undo.
    case progressTutorRequestDelete      = "progress.tutorRequestDelete"
    case progressTutorRequestDeleteTitle = "progress.tutorRequestDeleteTitle"
    case progressTutorRequestDeleteBody  = "progress.tutorRequestDeleteBody"

    // Why a sheet's Save is unavailable: a missing question, an over-long one, and the booking date.
    case progressTutorRequestMessageRequired = "progress.tutorRequestMessageRequired"
    case progressTutorRequestMessageTooLong  = "progress.tutorRequestMessageTooLong"
    case progressTutorRequestDateRequired    = "progress.tutorRequestDateRequired"
    case progressTutorRequestDatePast        = "progress.tutorRequestDatePast"

    // MARK: F08 Shared folders
    case folderTitle              = "folder.title"
    case folderNewFolder          = "folder.newFolder"
    case folderEmptyTitle         = "folder.emptyTitle"
    case folderEmptyBody          = "folder.emptyBody"
    case folderNameLabel          = "folder.nameLabel"
    case folderNamePlaceholder    = "folder.namePlaceholder"
    case folderCreate             = "folder.create"
    case folderCreating           = "folder.creating"
    case folderItemsTab           = "folder.itemsTab"
    case folderMembersTab         = "folder.membersTab"
    case folderNoItems            = "folder.noItems"
    case folderAddItem            = "folder.addItem"
    case folderAddItemsTitle      = "folder.addItemsTitle"
    case folderAddMember          = "folder.addMember"
    case folderMemberNameLabel    = "folder.memberNameLabel"
    case folderMemberNamePlaceholder = "folder.memberNamePlaceholder"
    case folderPermissionLabel    = "folder.permissionLabel"
    case folderRoleOwner          = "folder.roleOwner"
    case folderRoleEditor         = "folder.roleEditor"
    case folderRoleViewer         = "folder.roleViewer"
    case folderRoleCommenter      = "folder.roleCommenter"
    case folderPermissionView     = "folder.permission.view"
    case folderPermissionComment  = "folder.permission.comment"
    case folderPermissionEdit     = "folder.permission.edit"
    case folderItemCount          = "folder.itemCount"
    case folderMemberCount        = "folder.memberCount"
    case folderMemberExists       = "folder.memberExists"

    // MARK: F10 Resource bookmarks
    case bookmarkTitle            = "bookmark.title"
    case bookmarkNewCollection    = "bookmark.newCollection"
    case bookmarkEmptyTitle       = "bookmark.emptyTitle"
    case bookmarkEmptyBody        = "bookmark.emptyBody"
    case bookmarkOfflineNote      = "bookmark.offlineNote"
    case bookmarkBrowseLibrary    = "bookmark.browseLibrary"
    case bookmarkNameLabel        = "bookmark.nameLabel"
    case bookmarkNamePlaceholder  = "bookmark.namePlaceholder"
    case bookmarkCreate           = "bookmark.create"
    case bookmarkCreating         = "bookmark.creating"
    case bookmarkItemCount        = "bookmark.itemCount"
    case bookmarkOfflineCount     = "bookmark.offlineCount"
    case bookmarkOfflineBadge     = "bookmark.offlineBadge"
    case bookmarkNoItems          = "bookmark.noItems"
    case bookmarkSavedOn          = "bookmark.savedOn"
    case bookmarkRemove           = "bookmark.remove"
    case bookmarkMove             = "bookmark.move"
    case bookmarkMoveTitle        = "bookmark.moveTitle"
    case bookmarkShare            = "bookmark.share"
    case bookmarkSelect           = "bookmark.select"
    case bookmarkSaveSheetTitle   = "bookmark.saveSheetTitle"
    case bookmarkSaveTo           = "bookmark.saveTo"
    case bookmarkCreateNew        = "bookmark.createNew"
    case bookmarkSaveOffline      = "bookmark.saveOffline"
    case bookmarkSaveOfflineHint  = "bookmark.saveOfflineHint"
    case bookmarkSave             = "bookmark.save"
    case bookmarkSaving           = "bookmark.saving"
    case bookmarkExists           = "bookmark.exists"
    case bookmarkNoCollections    = "bookmark.noCollections"

    // MARK: F09 Group revision spaces
    case groupTitle              = "group.title"
    case groupNewGroup           = "group.newGroup"
    case groupEmptyTitle         = "group.emptyTitle"
    case groupEmptyBody          = "group.emptyBody"
    case groupNameLabel          = "group.nameLabel"
    case groupNamePlaceholder    = "group.namePlaceholder"
    case groupCreate             = "group.create"
    case groupCreating           = "group.creating"
    case groupMemberCount        = "group.memberCount"
    /// The singular reading. English cannot say "1 members", and a `%d` key has no way to agree with
    /// its noun, so a group of one gets a sentence of its own.
    case groupMemberCountOne     = "group.memberCount.one"
    case groupJoinTitle          = "group.joinTitle"
    case groupJoinCodeLabel      = "group.joinCodeLabel"
    case groupJoinCodePlaceholder = "group.joinCodePlaceholder"
    case groupJoin               = "group.join"
    case groupJoining            = "group.joining"
    case groupJoinCodeInvalid    = "group.joinCodeInvalid"
    case groupJoinAlreadyMember  = "group.joinAlreadyMember"
    case groupInviteCodeLabel    = "group.inviteCodeLabel"
    case groupChatTitle          = "group.chatTitle"
    case groupChatPlaceholder    = "group.chatPlaceholder"
    case groupChatSend           = "group.chatSend"
    case groupChatEmpty          = "group.chatEmpty"
    case groupBoardHeading       = "group.boardHeading"
    case groupNoResources        = "group.noResources"
    case groupMembersHeading     = "group.membersHeading"
    case groupStartQuiz          = "group.startQuiz"
    case groupQuizLobbyTitle     = "group.quizLobbyTitle"
    case groupQuizReady          = "group.quizReady"
    case groupQuizWaitingHost    = "group.quizWaitingHost"
    case groupQuizStart          = "group.quizStart"
    case groupQuizQuestionProgress = "group.quizQuestionProgress"
    case groupQuizProgressStrip  = "group.quizProgressStrip"
    case groupQuizLeaderboard    = "group.quizLeaderboard"
    case groupQuizScorePoints    = "group.quizScorePoints"
    case groupQuizChallengeRematch = "group.quizChallengeRematch"
    case groupQuizReviewAnswers  = "group.quizReviewAnswers"
    case groupQuizResultsTitle   = "group.quizResultsTitle"
    case groupQuizTimeLeft       = "group.quizTimeLeft"
    case groupLiveNow            = "group.liveNow"
    case groupNextSession        = "group.nextSession"
    case groupPresenceOnline     = "group.presenceOnline"
    case groupQuizNoQuizzes      = "group.quizNoQuizzes"

    // MARK: F14 Notifications & reminders
    case notificationInboxTitle        = "notification.inboxTitle"
    case notificationSettingsTitle     = "notification.settingsTitle"
    case notificationSettingsAccount    = "notification.settingsAccount"
    // Appearance (Settings › Appearance): the app's light/dark/system switch.
    case appearanceTitle               = "appearance.title"
    case appearanceSystem              = "appearance.system"
    case appearanceLight               = "appearance.light"
    case appearanceDark                = "appearance.dark"
    case notificationEmptyTitle        = "notification.emptyTitle"
    case notificationEmptyBody         = "notification.emptyBody"
    case notificationMarkAllRead       = "notification.markAllRead"
    case notificationMarkRead          = "notification.markRead"
    case notificationUnread            = "notification.unread"
    case notificationToday             = "notification.today"
    case notificationYesterday         = "notification.yesterday"
    case notificationEarlier           = "notification.earlier"
    case notificationKindStudyReminder = "notification.kind.studyReminder"
    case notificationKindQuizDue       = "notification.kind.quizDue"
    case notificationKindGroupActivity = "notification.kind.groupActivity"
    case notificationKindAchievement   = "notification.kind.achievement"
    case notificationKindSystem        = "notification.kind.system"
    case notificationReminderBody      = "notification.reminderBody"
    case notificationQuietHours        = "notification.quietHours"
    case notificationQuietHoursCaption = "notification.quietHoursCaption"
    case notificationSave              = "notification.save"
    case notificationSaving            = "notification.saving"
    case notificationSaved             = "notification.saved"
    case notificationTestReminder      = "notification.testReminder"
    case notificationTestReminderBody  = "notification.testReminderBody"
    case notificationTestReminderSent  = "notification.testReminderSent"
    case notificationPermissionTitle   = "notification.permissionTitle"
    case notificationPermissionBody    = "notification.permissionBody"
    case notificationPermissionEnable  = "notification.permissionEnable"
    case notificationPermissionNotNow  = "notification.permissionNotNow"
    case notificationPermissionGranted = "notification.permissionGranted"
    case notificationPermissionDenied  = "notification.permissionDenied"
    case notificationOfflineBanner     = "notification.offlineBanner"

    // MARK: M05 Global search
    case searchTitle          = "search.title"
    case searchPrompt         = "search.prompt"
    case searchEmptyTitle     = "search.emptyTitle"
    case searchEmptyBody      = "search.emptyBody"
    case searchRecentHeading  = "search.recentHeading"
    case searchClearRecent    = "search.clearRecent"
    case searchScopeAll       = "search.scopeAll"
    case searchKindMaterial   = "search.kind.material"
    case searchKindSummary    = "search.kind.summary"
    case searchKindDeck       = "search.kind.deck"
    case searchKindQuiz       = "search.kind.quiz"
    case searchKindFolder     = "search.kind.folder"
    case searchKindBookmark   = "search.kind.bookmark"
    case searchResultCount    = "search.resultCount"
    case searchDeckCount      = "search.deckCount"
    case searchQuizCount      = "search.quizCount"

    // MARK: F12 Admin, AI configuration (K07/K08)
    case adminTitle              = "admin.title"
    case adminPolicyLabel        = "admin.policyLabel"
    case adminPolicyOnDeviceFirst = "admin.policy.onDeviceFirst"
    case adminPolicyCloudFirst   = "admin.policy.cloudFirst"
    case adminPolicyOfflineOnly  = "admin.policy.offlineOnly"
    case adminPolicyHint         = "admin.policyHint"
    case adminQuotaLabel         = "admin.quotaLabel"
    case adminQuotaHint          = "admin.quotaHint"
    case adminQuotaUsePlanDefault = "admin.quotaUsePlanDefault"
    case adminQuotaValue         = "admin.quotaValue"
    case adminCostHeading        = "admin.costHeading"
    case adminCostUsed           = "admin.costUsed"
    case adminCostOnDeviceNote   = "admin.costOnDeviceNote"
    case adminSave               = "admin.save"
    case adminSaving             = "admin.saving"
    case adminSavedTitle         = "admin.savedTitle"
    case adminAuditHeading       = "admin.auditHeading"
    case adminAuditEmpty         = "admin.auditEmpty"
    case adminAuditConfigChanged = "admin.auditConfigChanged"
    case adminAuditRoleChanged    = "admin.auditRoleChanged"
    case adminAuditAccountChanged = "admin.auditAccountChanged"

    // MARK: F12 Admin, directory & dashboard (K01–K03)
    case adminDashboardTitle      = "admin.dashboardTitle"
    case adminStatusActive        = "admin.status.active"
    case adminStatusSuspended     = "admin.status.suspended"
    case adminKpiUsers            = "admin.kpi.users"
    case adminKpiActive           = "admin.kpi.active"
    case adminKpiAtRisk           = "admin.kpi.atRisk"
    case adminKpiAIToday          = "admin.kpi.aiToday"
    case adminManageHeading       = "admin.manageHeading"
    case adminUsersTitle          = "admin.usersTitle"
    case adminUsersSearchPlaceholder = "admin.usersSearchPlaceholder"
    case adminUsersEmptyTitle     = "admin.usersEmptyTitle"
    case adminUsersEmptyBody      = "admin.usersEmptyBody"
    case adminFilterAll           = "admin.filterAll"
    case adminMasteryValue        = "admin.masteryValue"
    case adminLastActive          = "admin.lastActive"
    case adminRoleLabel           = "admin.roleLabel"
    case adminAccountTitle        = "admin.accountTitle"
    case adminSuspend             = "admin.suspend"
    case adminReactivate          = "admin.reactivate"
    case adminSuspendConfirmTitle = "admin.suspendConfirm.title"
    case adminSuspendConfirmBody  = "admin.suspendConfirm.body"
    case adminRoleConfirmTitle    = "admin.roleConfirm.title"
    case adminRoleConfirmBody     = "admin.roleConfirm.body"
    case adminNoMastery           = "admin.noMastery"

    // MARK: F12 Admin - audit log (K08)
    case adminAuditLogTitle             = "admin.auditLog.title"
    case adminAuditLogSearchPlaceholder = "admin.auditLog.searchPlaceholder"
    case adminAuditLogActors            = "admin.auditLog.actors"
    case adminAuditLogActions           = "admin.auditLog.actions"
    case adminAuditLogAllActors         = "admin.auditLog.allActors"
    case adminAuditLogAllActions        = "admin.auditLog.allActions"
    case adminAuditLogEmptyTitle        = "admin.auditLog.emptyTitle"
    case adminAuditLogEmptyBody         = "admin.auditLog.emptyBody"
    case adminAuditLogFilteredEmptyTitle = "admin.auditLog.filteredEmptyTitle"
    case adminAuditLogFilteredEmptyBody = "admin.auditLog.filteredEmptyBody"
    case adminAuditLogExport            = "admin.auditLog.export"
    case adminAuditLogExportFileName    = "admin.auditLog.exportFileName"
    case adminAuditLogAppendOnly        = "admin.auditLog.appendOnly"
    case adminAuditLogEntry             = "admin.auditLog.entry"
    case adminAuditModerationApproved   = "admin.auditModerationApproved"
    case adminAuditModerationRemoved    = "admin.auditModerationRemoved"
    case adminAuditModerationEscalated  = "admin.auditModerationEscalated"

    // MARK: F12 Admin - moderation queue (K04/K05)
    case adminModerationTitle            = "admin.moderation.title"
    case adminModerationEmptyTitle       = "admin.moderation.emptyTitle"
    case adminModerationEmptyBody        = "admin.moderation.emptyBody"
    case adminModerationFilteredEmptyTitle = "admin.moderation.filteredEmptyTitle"
    case adminModerationFilteredEmptyBody = "admin.moderation.filteredEmptyBody"
    case adminModerationFilterAll        = "admin.moderation.filterAll"
    case adminModerationContentLabel     = "admin.moderation.contentLabel"
    case adminModerationReporterLabel    = "admin.moderation.reporterLabel"
    case adminModerationReasonLabel      = "admin.moderation.reasonLabel"
    case adminModerationDecideHeading    = "admin.moderation.decideHeading"
    case adminModerationReasonPlaceholder = "admin.moderation.reasonPlaceholder"
    case adminModerationReasonRequired   = "admin.moderation.reasonRequired"
    case adminModerationShowDecided      = "admin.moderation.showDecided"
    case adminModerationDetailTitle      = "admin.moderation.detailTitle"
    case adminModerationStatusLabel      = "admin.moderation.statusLabel"
    case adminModerationAgeLabel         = "admin.moderation.ageLabel"
    case adminModerationDecisionLabel    = "admin.moderation.decisionLabel"
    case adminModerationOpenCount        = "admin.moderation.openCount"
    case adminModerationReportedBy       = "admin.moderation.reportedBy"
    case adminModerationAgeToday         = "admin.moderation.ageToday"
    case adminModerationAgeDays          = "admin.moderation.ageDays"
    case adminModerationKeep             = "admin.moderation.keep"
    case adminModerationKeepBody         = "admin.moderation.keepBody"
    case adminModerationRemove           = "admin.moderation.remove"
    case adminModerationRemoveBody       = "admin.moderation.removeBody"
    case adminModerationEscalate         = "admin.moderation.escalate"
    case adminModerationEscalateBody     = "admin.moderation.escalateBody"
    case adminReportKindSummary          = "admin.reportKind.summary"
    case adminReportKindDeck             = "admin.reportKind.deck"
    case adminReportKindQuiz             = "admin.reportKind.quiz"
    case adminReportKindComment          = "admin.reportKind.comment"
    case adminReportReasonSpam           = "admin.reportReason.spam"
    case adminReportReasonHarassment     = "admin.reportReason.harassment"
    case adminReportReasonMisinformation = "admin.reportReason.misinformation"
    case adminReportReasonCopyright      = "admin.reportReason.copyright"
    case adminReportReasonOther          = "admin.reportReason.other"
    case adminReportStatusPending        = "admin.reportStatus.pending"
    case adminReportStatusApproved       = "admin.reportStatus.approved"
    case adminReportStatusRemoved        = "admin.reportStatus.removed"
    case adminReportStatusEscalated      = "admin.reportStatus.escalated"
    case adminAuditTaxonomyChanged       = "admin.auditTaxonomyChanged"

    // MARK: F12 Admin - taxonomy management (K06)
    case adminTaxonomyTitle         = "admin.taxonomy.title"
    case adminTaxonomyKindSubject   = "admin.taxonomy.kind.subject"
    case adminTaxonomyKindTag       = "admin.taxonomy.kind.tag"
    case adminTaxonomyAdd           = "admin.taxonomy.add"
    case adminTaxonomyAddPlaceholder = "admin.taxonomy.addPlaceholder"
    case adminTaxonomyEdit          = "admin.taxonomy.edit"
    case adminTaxonomyRename        = "admin.taxonomy.rename"
    case adminTaxonomyRenameTitle   = "admin.taxonomy.renameTitle"
    case adminTaxonomyDelete        = "admin.taxonomy.delete"
    case adminTaxonomyMerge         = "admin.taxonomy.merge"
    case adminTaxonomyMergeTitle    = "admin.taxonomy.mergeTitle"
    case adminTaxonomyMergeBody     = "admin.taxonomy.mergeBody"
    case adminTaxonomyEmptyTitle    = "admin.taxonomy.emptyTitle"
    case adminTaxonomyEmptyBody     = "admin.taxonomy.emptyBody"
    case adminTaxonomyUsage         = "admin.taxonomy.usage"
    case adminTaxonomyUnused        = "admin.taxonomy.unused"
    case adminTaxonomyNameRequired  = "admin.taxonomy.nameRequired"
    case adminTaxonomyDuplicate     = "admin.taxonomy.duplicate"

    // MARK: F12 Admin - broadcast composer (K09)
    case adminAuditBroadcastSent          = "admin.auditBroadcastSent"
    case adminBroadcastTitle              = "admin.broadcast.title"
    case adminBroadcastAudienceLabel      = "admin.broadcast.audienceLabel"
    case adminBroadcastTitleLabel         = "admin.broadcast.titleLabel"
    case adminBroadcastTitlePlaceholder   = "admin.broadcast.titlePlaceholder"
    case adminBroadcastBodyLabel          = "admin.broadcast.bodyLabel"
    case adminBroadcastBodyPlaceholder    = "admin.broadcast.bodyPlaceholder"
    case adminBroadcastPreviewHeading     = "admin.broadcast.previewHeading"
    case adminBroadcastPreviewNow         = "admin.broadcast.previewNow"
    case adminBroadcastScheduleLabel      = "admin.broadcast.scheduleLabel"
    case adminBroadcastScheduleToggle     = "admin.broadcast.scheduleToggle"
    case adminBroadcastScheduleHint       = "admin.broadcast.scheduleHint"
    case adminBroadcastSend               = "admin.broadcast.send"
    case adminBroadcastConfirmTitle       = "admin.broadcast.confirmTitle"
    case adminBroadcastConfirmBody        = "admin.broadcast.confirmBody"
    case adminBroadcastSentTitle          = "admin.broadcast.sentTitle"
    case adminBroadcastRecentHeading      = "admin.broadcast.recentHeading"
    case adminBroadcastEmptyRecent        = "admin.broadcast.emptyRecent"
    case adminBroadcastAudienceSize       = "admin.broadcast.audienceSize"
    case adminBroadcastRecipients         = "admin.broadcast.recipients"
    case adminBroadcastRequired           = "admin.broadcast.required"
    case adminBroadcastStatusSent         = "admin.broadcast.status.sent"
    case adminBroadcastStatusScheduled    = "admin.broadcast.status.scheduled"
    case adminBroadcastAudienceEveryone   = "admin.broadcast.audience.everyone"
    case adminBroadcastAudienceStudents   = "admin.broadcast.audience.students"
    case adminBroadcastAudienceAtRisk     = "admin.broadcast.audience.atRisk"
    case adminBroadcastAudienceTutors     = "admin.broadcast.audience.tutors"
    case adminBroadcastAudienceEveryoneDetail = "admin.broadcast.audience.everyone.detail"
    case adminBroadcastAudienceStudentsDetail = "admin.broadcast.audience.students.detail"
    case adminBroadcastAudienceAtRiskDetail   = "admin.broadcast.audience.atRisk.detail"
    case adminBroadcastAudienceTutorsDetail   = "admin.broadcast.audience.tutors.detail"


    // MARK: F13 Subscription & Payments (L01–L10, B13)
    case subscriptionTitle            = "subscription.title"
    case subscriptionPaywallTitle     = "subscription.paywallTitle"
    case subscriptionPaywallSubtitle  = "subscription.paywallSubtitle"
    case subscriptionTermMonthly      = "subscription.termMonthly"
    case subscriptionTermAnnual       = "subscription.termAnnual"
    case subscriptionSavePercent      = "subscription.savePercent"
    case subscriptionRecommended      = "subscription.recommended"
    case subscriptionRestore          = "subscription.restore"
    case subscriptionPerMonth         = "subscription.perMonth"
    /// The annual counterpart, for the terms screen's title line: "Plus — BHD 19.000 per year".
    case subscriptionPerYear          = "subscription.perYear"
    case subscriptionCurrent          = "subscription.current"
    /// The one primary action on both plan screens. Carries the plan's name, so the button
    /// cannot disagree with the card that is highlighted above it.
    case subscriptionContinueWith     = "subscription.continueWith"
    /// L01's one-line description under each plan's name.
    case subscriptionTaglineFree      = "subscription.taglineFree"
    case subscriptionTaglinePlus      = "subscription.taglinePlus"
    case subscriptionTaglinePro       = "subscription.taglinePro"
    /// The monthly term's suffix, "BHD 2.900 **/ month**". Separate from `subscriptionPerMonth`
    /// because the annual term shows "BHD 1.583 per month" and the two are not interchangeable.
    case subscriptionPerMonthShort    = "subscription.perMonthShort"
    /// L01's monthly term's second line: "or BHD 19.000 a year, save 45%".
    case subscriptionOrAnnual         = "subscription.orAnnual"
    case subscriptionCompareTitle     = "subscription.compareTitle"
    /// The footnote under L02's table, which explains the price row it omits and owns the
    /// asterisk that `subscription.unlimitedMarked` carries.
    case subscriptionCompareNote      = "subscription.compareNote"
    /// L02's two status chips: which limit the app does NOT enforce yet, and what is still to come.
    ///
    /// The first chip used to claim that only the AI limit is checked, which stopped being true the
    /// moment the group and member caps were enforced from `PlanEntitlement`. It now names the one
    /// limit that genuinely is not: the saved-materials cap.
    case subscriptionChipMaterialsPending = "subscription.chipMaterialsPending"
    case subscriptionChipMembersProposed = "subscription.chipMembersProposed"
    /// L02's per-tier "leaves out" cards. The title takes the plan's name; the bodies take the
    /// catalogue's own numbers, so the sentence cannot drift from the table above it.
    case subscriptionLeavesOutTitle   = "subscription.leavesOutTitle"
    case subscriptionLeavesOutFree    = "subscription.leavesOutFree"
    case subscriptionLeavesOutPlus    = "subscription.leavesOutPlus"
    case subscriptionLeavesOutPro     = "subscription.leavesOutPro"
    case subscriptionFeatureAI        = "subscription.featureAI"
    case subscriptionFeatureMaterials = "subscription.featureMaterials"
    case subscriptionFeatureGroups    = "subscription.featureGroups"
    case subscriptionFeatureMembers   = "subscription.featureMembers"
    /// The two limits that are not a simple count: the private-group pair, publishing a quiz, and
    /// competitions. They are LOCKED on Free, which is why they need a value of their own.
    /// The profile screen's shortcut to the plan the student is on (F13's subscription screen).
    case profileMyPlan               = "profile.myPlan"
    /// The stars the account may still spend — earned minus what used coupons consumed.
    case rewardBalanceLabel          = "reward.balanceLabel"
    /// The per-contribution list: title, ratings, average, stars and state.
    case rewardContributionsTitle    = "reward.contributionsTitle"
    case rewardNoContributions       = "reward.noContributions"
    case rewardContributionRatings   = "reward.contributionRatings"
    case rewardContributionAverage   = "reward.contributionAverage"
    case rewardContributionStars     = "reward.contributionStars"
    case rewardContributionUntitled  = "reward.contributionUntitled"
    case rewardStatePending          = "reward.statePending"
    case rewardStateAwarded          = "reward.stateAwarded"
    case rewardStateNotEligible      = "reward.stateNotEligible"
    /// Marks a DEBUG sample row, so a fake contribution is never read as a real one.
    case rewardSample                = "reward.sample"
    case subscriptionFeatureGroupsMembers = "subscription.featureGroupsMembers"
    case subscriptionFeaturePublish   = "subscription.featurePublish"
    case subscriptionFeatureCompetitions = "subscription.featureCompetitions"
    /// "Locked" — a feature the tier does not have at all, as opposed to one it has zero of.
    case subscriptionLocked           = "subscription.locked"
    /// "1 × 5 members" — the private-group cell.
    case subscriptionGroupsMembersValue = "subscription.groupsMembersValue"
    /// "10 a month" — the competitions cell on Plus.
    case subscriptionPerMonthValue    = "subscription.perMonthValue"
    /// The subscription screen's allowance line: what the plan gives and what has been used.
    case subscriptionAIUsageLine      = "subscription.aiUsageLine"
    case subscriptionAIUsageUnlimited = "subscription.aiUsageUnlimited"
    /// "Private groups: 1 of 3" and "Competitions this month: 4 of 10" — the two counters beside the
    /// AI allowance, drawn from `PlanUsageProviding` and limited by `PlanEntitlement`.
    case subscriptionPrivateGroupsUsed = "subscription.privateGroupsUsed"
    case subscriptionCompetitionsUsed  = "subscription.competitionsUsed"
    /// Pro's form: the count with no ceiling.
    case subscriptionCompetitionsUnlimitedUsed = "subscription.competitionsUnlimitedUsed"
    case subscriptionUnlimited        = "subscription.unlimited"
    /// "Unlimited*" — the same word, marked for the footnote that qualifies it. A separate key
    /// rather than a `"*"` appended in code, so a language that marks footnotes differently
    /// (before the word, or with its own glyph) can say so.
    case subscriptionUnlimitedMarked  = "subscription.unlimitedMarked"
    /// "Up to 15 members per group (coming soon)" — the fourth card row. NOT ENFORCED: there is no
    /// server-side counterpart, and the copy says so rather than implying a cap the app applies.
    case subscriptionProposedMembers  = "subscription.proposedMembers"
    case subscriptionCheckoutTitle    = "subscription.checkoutTitle"
    case subscriptionPlanLabel        = "subscription.planLabel"
    case subscriptionTermLabel        = "subscription.termLabel"
    /// The gross list price for the plan and term, BEFORE any code — the row the design calls
    /// "Price (list)", and the number the discount row subtracts from.
    case subscriptionListPrice        = "subscription.listPrice"
    /// The footer under the plan cards: the flow is simulated AND the prices already contain the
    /// tax. Carries the rate, so the sentence cannot disagree with the arithmetic in `Order.build`.
    case subscriptionSimulatedPayment = "subscription.simulatedPayment"
    case subscriptionTotal            = "subscription.total"
    /// "Includes VAT 10%: BHD 1.382" — the tax PORTION inside the total, stated under the total
    /// row rather than as a line item, because it is not added on top of anything.
    case subscriptionIncludesVat      = "subscription.includesVat"
    case subscriptionPromoLabel       = "subscription.promoLabel"
    case subscriptionPromoPlaceholder = "subscription.promoPlaceholder"
    case subscriptionPromoApply       = "subscription.promoApply"
    case subscriptionPromoApplied     = "subscription.promoApplied"
    case subscriptionPromoInvalid     = "subscription.promoInvalid"
    /// "Promo code (STUDY20)" — the discount row's label, carrying the code that produced it so
    /// the student does not have to re-read the field to see which code won.
    case subscriptionPromoLine        = "subscription.promoLine"
    /// The Remove control beside an applied code.
    case subscriptionPromoRemove      = "subscription.promoRemove"
    /// What VoiceOver says for that control: "Remove" alone does not say what it removes.
    case subscriptionPromoRemoveLabel = "subscription.promoRemoveLabel"
    /// The honesty note under the code field: which codes are device-only test codes.
    case subscriptionPromoSandboxNote = "subscription.promoSandboxNote"
    case subscriptionTerms            = "subscription.terms"
    /// What the next screen will ask for, said before it asks.
    case subscriptionPaymentChoiceNote = "subscription.paymentChoiceNote"
    /// The one-line disclaimer under the payment choice, above the pay button.
    case subscriptionSimulatedCharge  = "subscription.simulatedCharge"
    case subscriptionProceed          = "subscription.proceed"
    case subscriptionPaymentTitle     = "subscription.paymentTitle"
    case subscriptionMethodTitle      = "subscription.methodTitle"
    /// The hint under Pay while no method has been chosen: the picker starts with nothing ticked, so
    /// the button is disabled and this says what would enable it.
    case subscriptionChooseMethodHint = "subscription.chooseMethodHint"
    case subscriptionMethodCard       = "subscription.methodCard"
    case subscriptionMethodBenefitPay = "subscription.methodBenefitPay"
    case subscriptionMethodApplePay   = "subscription.methodApplePay"
    case subscriptionMethodKnet       = "subscription.methodKnet"
    case subscriptionRedirectNote     = "subscription.redirectNote"
    /// The hint under the Pay button when Card is selected and no card is saved: a Card payment
    /// has nothing to charge until one exists.
    case subscriptionCardRequiredHint = "subscription.cardRequiredHint"
    case subscriptionPay              = "subscription.pay"
    case subscriptionSecureNote       = "subscription.secureNote"
    case subscriptionProcessing       = "subscription.processing"
    case subscriptionProcessingNote   = "subscription.processingNote"
    case subscriptionNeverDouble      = "subscription.neverDouble"
    case subscriptionSuccessTitle     = "subscription.successTitle"
    case subscriptionSuccessBody      = "subscription.successBody"
    case subscriptionReceipt          = "subscription.receipt"
    /// The receipt's three money rows: what the period cost, what credit covered, what the card was
    /// charged. `receiptAmount` ("Amount") is gone — it named only the charge, which is the figure a
    /// wallet-covered order makes zero.
    case subscriptionReceiptTotal     = "subscription.receiptTotal"
    case subscriptionReceiptWallet    = "subscription.receiptWallet"
    case subscriptionReceiptChargedNow = "subscription.receiptChargedNow"
    case subscriptionReceiptMethod    = "subscription.receiptMethod"
    case subscriptionReceiptReference = "subscription.receiptReference"
    case subscriptionReceiptDate      = "subscription.receiptDate"
    case subscriptionUnlocked         = "subscription.unlocked"
    case subscriptionFailedTitle      = "subscription.failedTitle"
    case subscriptionOtherMethod      = "subscription.otherMethod"
    case subscriptionCardEnding       = "subscription.cardEnding"
    case subscriptionCurrentPlanLabel = "subscription.currentPlanLabel"
    /// "Ends on 12 Jan 2027" — the period's end. NOT "Renews on": nothing is charged at renewal, so
    /// a renewal date would be a charge the app never makes.
    case subscriptionEndsOn           = "subscription.endsOn"
    /// "Cancelled. Ends on 12 Jan 2027" — the same date, after the student has turned renewal off.
    case subscriptionCancelledEndsOn  = "subscription.cancelledEndsOn"
    case subscriptionPaymentMethods   = "subscription.paymentMethods"
    case subscriptionDefaultBadge     = "subscription.defaultBadge"
    case subscriptionMakeDefault      = "subscription.makeDefault"
    case subscriptionUpgrade          = "subscription.upgrade"
    case subscriptionCancel           = "subscription.cancel"
    case subscriptionCancelConfirmTitle = "subscription.cancelConfirmTitle"
    case subscriptionCancelConfirmBody  = "subscription.cancelConfirmBody"
    case subscriptionKeepPlan         = "subscription.keepPlan"
    case subscriptionConfirmCancel    = "subscription.confirmCancel"
    case subscriptionCancelledNote    = "subscription.cancelledNote"
    case subscriptionFreeBody         = "subscription.freeBody"
    case subscriptionHistory          = "subscription.history"
    case subscriptionNoHistory        = "subscription.noHistory"
    // L10's wallet: the balance, the ledger behind it, and the rows a credit or a debit is.
    case subscriptionWallet            = "subscription.wallet"
    case subscriptionWalletBalance     = "subscription.walletBalance"
    case subscriptionWalletEmpty       = "subscription.walletEmpty"
    case subscriptionWalletUsed        = "subscription.walletUsed"
    case subscriptionWalletCoversOrder = "subscription.walletCoversOrder"
    case walletReasonUnusedPeriod      = "wallet.reason.unusedPeriod"
    case walletReasonCancelledNow      = "wallet.reason.cancelledNow"
    case walletReasonPayment           = "wallet.reason.payment"
    /// L03's last summary row, after the wallet line: price → discount → wallet → total to pay.
    case subscriptionTotalToPay        = "subscription.totalToPay"

    // MARK: L03's one choice
    // The summary asks HOW the order is settled, once: full price, the wallet balance, or a code.
    // Exactly one applies, so the wallet is spent only for the wallet choice and the code field is
    // drawn only for the code choice. Each card carries the line that says what it does, because a
    // choice between three ways of paying is not answerable from three labels.
    /// The group's name, on screen and in the accessibility tree — "Total to pay" would have been a
    /// second copy of the row above it, and names a figure rather than a decision.
    case subscriptionChoiceHeading          = "subscription.choice.heading"
    case subscriptionChoiceFullPrice        = "subscription.choice.fullPrice"
    case subscriptionChoiceFullPriceDetail  = "subscription.choice.fullPriceDetail"
    /// `%@` is the credit available, already formatted as money — the balance plus any unused value
    /// of the plan being moved off.
    case subscriptionChoiceWallet           = "subscription.choice.wallet"
    case subscriptionChoiceWalletDetail     = "subscription.choice.walletDetail"
    /// Said in the wallet card's own line when there is nothing to spend, so the disabled choice
    /// explains itself instead of looking broken.
    case subscriptionChoiceWalletEmpty      = "subscription.choice.walletEmpty"
    case subscriptionChoiceCoupon           = "subscription.choice.coupon"
    case subscriptionChoiceCouponDetail     = "subscription.choice.couponDetail"
    /// What a LOCKED card says instead of its own line. The wallet and the coupon are the two savings
    /// and an order carries one, so choosing either locks the other — and the sentence names the way
    /// out rather than leaving a grey card unexplained.
    case subscriptionChoiceLocked           = "subscription.choice.locked"
    /// The Remove control under the choice in use, and its accessible label. Removing returns the
    /// summary to "Pay full price" and unlocks both savings.
    case subscriptionChoiceRemove           = "subscription.choice.remove"
    case subscriptionChoiceRemoveLabel      = "subscription.choice.removeLabel"
    /// The two amounts the wallet choice really produces: what the payment method is asked for, and
    /// what is left in the wallet. Two `%@`s, both pre-formatted money.
    ///
    /// A percentage is an OFFER; once the credit caps it, the offer is not the payment. This states the
    /// outcome, so the three chips never have to be trusted to arithmetic the student did not do.
    case subscriptionChoiceWalletSplit     = "subscription.choice.walletSplit"

    // MARK: L03's wallet share
    // How much of the price comes out of the wallet, as one of three percentages taken from
    // `CheckoutViewModel.walletPercentChoices`.
    /// "25 %" — one choice in the row.
    case subscriptionWalletPercent         = "subscription.walletPercent"
    /// "Wallet (50 %)" — the summary row's label. Takes the chosen percentage, so the row says how its
    /// amount was arrived at rather than only what it is.
    case subscriptionWalletPercentLine     = "subscription.walletPercentLine"
    /// Shown under the summary when an upgrade earns credit that this order does NOT spend: the
    /// value still goes to the wallet in full, and the summary says so rather than letting the
    /// student find it there later. `%@` is the amount, already formatted.
    case subscriptionUpgradeCreditNote      = "subscription.upgradeCreditNote"

    /// The month's one discount has already been taken, so a code buys nothing this time.
    case subscriptionDiscountUsedThisMonth = "subscription.discountUsedThisMonth"
    /// The documented sandbox card, said before it is used.
    case subscriptionSandboxDeclineHint = "subscription.sandboxDeclineHint"
    /// The primary action when the wallet covers the order and there is nothing to charge.
    case subscriptionCompleteOrder     = "subscription.completeOrder"
    /// The paywall's statement in place of a disabled "Continue with" button.
    case subscriptionCurrentPlanButton = "subscription.currentPlanButton"
    /// Why Plus is not offered while a Pro period is running.
    case subscriptionAvailableAfterPro = "subscription.availableAfterPro"
    case subscriptionCancelNow         = "subscription.cancelNow"
    case subscriptionResume            = "subscription.resume"
    case subscriptionDeclined          = "subscription.declined"
    case subscriptionUpgradeToPro      = "subscription.upgradeToPro"
    /// "Cancel now adds BHD 1.450 to your wallet." — the retention alert's second sentence.
    case subscriptionCancelNowCredit   = "subscription.cancelNowCredit"
    /// The reward-coupon offer on the order summary (L03). It takes the coupon's FIXED amount and
    /// the plan's name, and it is applied as a `PromoCode` so the order and VAT arithmetic have one
    /// path. The amount rather than a percentage, because that is what a star coupon is worth.
    case subscriptionRewardCouponOffer     = "subscription.rewardCouponOffer"
    case subscriptionRewardCouponApply     = "subscription.rewardCouponApply"
    case subscriptionRewardCouponApplied   = "subscription.rewardCouponApplied"
    /// Why a reward coupon and a typed code cannot both be applied: they are both discounts on the
    /// same total, and the checkout applies exactly one.
    case subscriptionRewardCouponExclusive = "subscription.rewardCouponExclusive"
    /// A typed star code whose coupon is spent, lapsed, or no longer affordable.
    case subscriptionRewardCouponUnavailable = "subscription.rewardCouponUnavailable"
    /// A typed star code issued for a different plan than the one being bought.
    case subscriptionRewardCouponOtherPlan = "subscription.rewardCouponOtherPlan"
    /// Why a monthly term is not offered while an annual period is running.
    case subscriptionAvailableAfterAnnual  = "subscription.availableAfterAnnual"

    // MARK: F13 "Before you subscribe"
    //
    // The terms screen, opened from the checkout's terms line and from the subscription screen.
    // `subscription.beforePlanLine` takes the plan's name, the price and "per month"/"per year";
    // the benefit lines are built from `PaymentCatalogue.entitlements`, so the figures are the ones
    // the app enforces rather than a second copy typed into the copy.
    case subscriptionBeforeTitle            = "subscription.beforeTitle"
    case subscriptionBeforePlanLine         = "subscription.beforePlanLine"
    case subscriptionBeforeGetTitle         = "subscription.beforeGetTitle"
    case subscriptionBeforeKnowTitle        = "subscription.beforeKnowTitle"
    case subscriptionBeforeAccept           = "subscription.beforeAccept"
    case subscriptionBeforeBenefitAI        = "subscription.beforeBenefitAI"
    case subscriptionBeforeBenefitAIUnlimited = "subscription.beforeBenefitAIUnlimited"
    case subscriptionBeforeBenefitMaterials = "subscription.beforeBenefitMaterials"
    case subscriptionBeforeBenefitMaterialsUnlimited = "subscription.beforeBenefitMaterialsUnlimited"
    case subscriptionBeforeBenefitGroups    = "subscription.beforeBenefitGroups"
    case subscriptionBeforeBenefitPublish   = "subscription.beforeBenefitPublish"
    case subscriptionBeforeBenefitCompetitions = "subscription.beforeBenefitCompetitions"
    case subscriptionBeforeBenefitCompetitionsUnlimited = "subscription.beforeBenefitCompetitionsUnlimited"
    /// A feature the chosen tier does not have at all, with the tier's own label in front of it.
    case subscriptionBeforeBenefitLocked    = "subscription.beforeBenefitLocked"
    case subscriptionBeforeKnowSimulated    = "subscription.beforeKnowSimulated"
    case subscriptionBeforeKnowOneDiscount  = "subscription.beforeKnowOneDiscount"
    case subscriptionBeforeKnowCancelAtEnd  = "subscription.beforeKnowCancelAtEnd"
    case subscriptionBeforeKnowCancelNow    = "subscription.beforeKnowCancelNow"
    case subscriptionBeforeKnowWallet       = "subscription.beforeKnowWallet"
    /// Carries the coupon's own validity, so the sentence cannot promise a window the rule does not.
    case subscriptionBeforeKnowCoupons      = "subscription.beforeKnowCoupons"
    /// The line in checkout that opens the terms screen.
    case subscriptionTermsLink              = "subscription.termsLink"

    // MARK: F13 the subscription screen's plan summary
    //
    // What the plan unlocks and locks (read from `PlanEntitlement`), and one line naming the star
    // balance with either the coupon it has earned or the stars left to the next tier.
    case subscriptionIncludesTitle          = "subscription.includesTitle"
    case subscriptionStarsBalance           = "subscription.starsBalance"
    case subscriptionStarsCoupon            = "subscription.starsCoupon"
    case subscriptionStarsToNext            = "subscription.starsToNext"

    // MARK: F13 the subscription screen's section grid
    //
    // The screen keeps the current-plan card, then offers its six sections as a grid of buttons, each
    // opening a screen of its own. These are the BUTTON labels — separate keys from the panel
    // headings they open (a button is a place, a heading is a statement), so the grid can be
    // reworded without rewriting the screen it leads to.
    case subscriptionGridFeatures           = "subscription.grid.features"
    case subscriptionGridWallet             = "subscription.grid.wallet"
    case subscriptionGridCards              = "subscription.grid.cards"
    case subscriptionGridHistory            = "subscription.grid.history"
    case subscriptionGridStars              = "subscription.grid.stars"
    case subscriptionGridTerms              = "subscription.grid.terms"

    // MARK: F13 saved cards ("Card details")
    //
    // The saved-card screen and its add-card sheet. `savedCards.cardLine` is "brand •••• last4";
    // `savedCards.expiryValue` is the numeric "MM/YY" pattern, kept here so a translator owns the
    // order of the two numbers. This build charges nobody, so any number of a card's length is
    // accepted.
    case savedCardsTitle              = "savedCards.title"
    case savedCardsAdd                = "savedCards.add"
    /// The payment-flow step forward: hands the chosen card back to `PaymentView` and enables Pay.
    case savedCardsContinueToPayment  = "savedCards.continueToPayment"
    case savedCardsSave               = "savedCards.save"
    case savedCardsSecurityNote       = "savedCards.securityNote"
    case savedCardsSimulatedNote      = "savedCards.simulatedNote"
    case savedCardsEmptyTitle         = "savedCards.emptyTitle"
    case savedCardsEmptyBody          = "savedCards.emptyBody"
    case savedCardsSetDefault         = "savedCards.setDefault"
    case savedCardsRemove             = "savedCards.remove"
    case savedCardsActions            = "savedCards.actions"
    case savedCardsCardLine           = "savedCards.cardLine"
    /// "%@ · default" — the Card row's second line when a default card exists. Takes
    /// `savedCards.cardLine` as its one argument, so "Visa •••• 4242" is spelled once.
    case savedCardsDefaultLine        = "savedCards.defaultLine"
    case savedCardsExpiryLine         = "savedCards.expiryLine"
    case savedCardsExpiryValue        = "savedCards.expiryValue"
    case savedCardsNumberLabel        = "savedCards.numberLabel"
    case savedCardsNumberPlaceholder  = "savedCards.numberPlaceholder"
    case savedCardsExpiryLabel        = "savedCards.expiryLabel"
    case savedCardsExpiryPlaceholder  = "savedCards.expiryPlaceholder"
    case savedCardsCVVLabel           = "savedCards.cvvLabel"
    case savedCardsCVVPlaceholder     = "savedCards.cvvPlaceholder"
    case savedCardsHolderLabel        = "savedCards.holderLabel"
    case savedCardsHolderPlaceholder  = "savedCards.holderPlaceholder"
    case savedCardsTestCardHint       = "savedCards.testCardHint"
    case savedCardsErrorTestCard      = "savedCards.error.testCard"
    case savedCardsErrorExpiry        = "savedCards.error.expiry"
    case savedCardsErrorExpired       = "savedCards.error.expired"
    case savedCardsErrorCVV           = "savedCards.error.cvv"
    case savedCardsErrorHolder        = "savedCards.error.holder"

    // MARK: F13 star rewards and coupons
    //
    // The "My stars & coupons" screen, and the coupon the checkout offers. Every sentence about a
    // coupon says it is SIMULATED: there is no issuing authority behind one, and it can only
    // discount this app's own simulated checkout. `reward.progressOf` takes the account's stars and
    // the next tier's; `reward.couponLine` takes the coupon's FIXED amount as money and the plan's
    // name, and `reward.couponCode` takes the code the coupon can be typed as.
    case rewardTitle             = "reward.title"
    case rewardStarsLabel        = "reward.starsLabel"
    case rewardProgressOf        = "reward.progressOf"
    case rewardProgressRemaining = "reward.progressRemaining"
    case rewardAllUnlocked       = "reward.allUnlocked"
    case rewardCouponsTitle      = "reward.couponsTitle"
    case rewardCouponLine        = "reward.couponLine"
    /// "Code: STARS-PRO-7K3M9Q" — the text the student types at checkout, shown on the coupon row.
    case rewardCouponCode        = "reward.couponCode"

    // MARK: F13 "How to earn"
    //
    // The explainer on the stars screen. It used to be one long "How stars work" panel with a worked
    // example; it is now three steps and ONE compact table, and the rules that used to be printed
    // inline have moved into a collapsed "Rules" disclosure. Every figure it shows is still computed
    // from the rule — the average table calls `StarRewards.value(average:)`, the tier table reads
    // `RewardTier`, and each step body asks `StarRewards` for the quorum, the qualifying average and
    // the per-quiz cap — so these keys carry only the WORDS and the placeholders.
    case rewardHowToEarnTitle    = "reward.howToEarnTitle"
    /// The three steps, in the order the rule applies them: share, collect ratings, earn stars.
    case rewardEarnShareTitle    = "reward.earnShareTitle"
    case rewardEarnShareBody     = "reward.earnShareBody"
    case rewardEarnRatingsTitle  = "reward.earnRatingsTitle"
    /// Takes the quorum's floor, its cap and the qualifying average — all three asked of the rule.
    case rewardEarnRatingsBody   = "reward.earnRatingsBody"
    case rewardEarnValueTitle    = "reward.earnValueTitle"
    /// Takes stars-per-point and the per-quiz cap, both read from `StarRewards`.
    case rewardEarnValueBody     = "reward.earnValueBody"
    /// The two column headings, one per half of the compact table: "Average quiz rating → stars",
    /// "Stars → coupon".
    case rewardHowRatingHeading  = "reward.howRatingHeading"
    case rewardHowCouponHeading  = "reward.howCouponHeading"
    /// "Below 4.0" — the row that says what a mediocre quiz earns. Takes the qualifying average, so
    /// raising the bar moves the label with it.
    case rewardHowBelowQualifying = "reward.howBelowQualifying"
    /// "50 stars" — the left column of the tier table.
    case rewardHowTierStars      = "reward.howTierStars"
    /// The collapsed disclosure's own label. It holds the four notes below AND the simulated-coupon
    /// warning, so the screen no longer prints five paragraphs above the fold.
    case rewardRulesTitle        = "reward.rulesTitle"
    /// "Stars are added 7 days after the competition starts." — takes `StarRewards.ratingWindowDays`,
    /// the same constant the award rule waits out, so the words cannot undercut the wait.
    case rewardStarsAddedNote    = "reward.starsAddedNote"

    // MARK: F13 the stars card on checkout
    //
    // The three figures the coupon card shows, the coupon's own two numbers, and the two sentences
    // about money. Every placeholder is filled by the view model from `StarRedemption`,
    // `RewardTier` and `PaymentCatalogue`; these keys carry only words.
    /// "Your stars" — the card's own title. Distinct from `youHave`, which labels the number.
    case subscriptionStarsTitle      = "subscription.stars.title"
    case subscriptionStarsEarned     = "subscription.stars.earned"
    case subscriptionStarsUsedBefore = "subscription.stars.usedBefore"
    case subscriptionStarsYouHave    = "subscription.stars.youHave"
    /// "6% off" — the coupon's share of the list price for the selected term.
    case subscriptionStarsPercentOff = "subscription.stars.percentOff"
    /// "This coupon uses 50 stars" — takes the coupon's tier cost.
    case subscriptionStarsCouponUses = "subscription.stars.couponUses"
    /// "20 left" — takes what the account keeps after spending the coupon.
    case subscriptionStarsLeft       = "subscription.stars.left"
    /// "You pay BHD 6.920 instead of BHD 7.500".
    case subscriptionStarsPayInstead = "subscription.stars.payInstead"
    /// "30 more stars to get BHD 0.580 off Plus".
    case subscriptionStarsMoreToGet  = "subscription.stars.moreToGet"
    /// "50 stars = BHD 0.580 off Plus (6% off)" — one per `RewardTier`.
    case subscriptionStarsTierExample = "subscription.stars.tierExample"
    case subscriptionStarsAfterPayment = "subscription.stars.afterPayment"
    /// Why the steps read the way they do: a FREE account's opinion does not count.
    case rewardHowNotePaidOnly   = "reward.howNotePaidOnly"
    /// "A quiz needs 3 to 5 Plus and Pro ratings before its stars count, depending on the group
    /// size." Both numbers come from `StarRewards.requiredRaters` — the floor and the cap of it.
    case rewardHowNoteQuorum     = "reward.howNoteQuorum"
    /// "A coupon lasts 30 days." — the window comes from the coupon itself.
    case rewardHowNoteValidity   = "reward.howNoteValidity"
    case rewardCouponExpiry      = "reward.couponExpiry"
    /// "Ready" — the badge a coupon carries while it can still be spent. The third state beside
    /// Used and Expired, so a usable coupon is never the one row with nothing to say about itself.
    case rewardCouponReady       = "reward.couponReady"
    case rewardCouponUsed        = "reward.couponUsed"
    case rewardCouponExpired     = "reward.couponExpired"
    case rewardNoCoupons         = "reward.noCoupons"
    case rewardSimulatedNote     = "reward.simulatedNote"
    case rewardEmptyTitle        = "reward.emptyTitle"
    case rewardEmptyBody         = "reward.emptyBody"

    // MARK: F13 emailed receipt
    case receiptEmailButton           = "receipt.email.button"
    case receiptEmailHint             = "receipt.email.hint"
    case receiptEmailSent             = "receipt.email.sent"
    case receiptEmailShare            = "receipt.email.share"
    case receiptEmailSubject          = "receipt.email.subject"
    case receiptHeading               = "receipt.heading"
    case receiptGreeting              = "receipt.greeting"
    case receiptThanks                = "receipt.thanks"
    case receiptPlan                  = "receipt.plan"
    case receiptSubtotal              = "receipt.subtotal"
    case receiptVat                   = "receipt.vat"
    case receiptTotal                 = "receipt.total"
    case receiptFooter                = "receipt.footer"

    // MARK: F11 Tutor content studio (J01–J10)
    case tutorDashboardTitle        = "tutor.dashboardTitle"
    case tutorKpiStudents           = "tutor.kpiStudents"
    case tutorKpiActive             = "tutor.kpiActive"
    case tutorKpiMastery            = "tutor.kpiMastery"
    case tutorKpiAtRisk             = "tutor.kpiAtRisk"
    case tutorCreateCourse          = "tutor.createCourse"
    case tutorCoursesHeading        = "tutor.coursesHeading"
    case tutorNoCourses             = "tutor.noCourses"
    case tutorReviewBadge           = "tutor.reviewBadge"
    case tutorCourseEnrolments      = "tutor.courseEnrolments"
    case tutorCourseMaterials       = "tutor.courseMaterials"
    case tutorCourseArchived        = "tutor.courseArchived"
    case tutorArchive               = "tutor.archive"
    case tutorUnarchive             = "tutor.unarchive"
    case tutorTermDates             = "tutor.termDates"
    case tutorNewCourse             = "tutor.newCourse"
    case tutorEditCourse            = "tutor.editCourse"
    case tutorCourseNameLabel       = "tutor.courseNameLabel"
    case tutorCourseNamePlaceholder = "tutor.courseNamePlaceholder"
    case tutorCourseCodeLabel       = "tutor.courseCodeLabel"
    case tutorCourseCodePlaceholder = "tutor.courseCodePlaceholder"
    case tutorTermStartLabel        = "tutor.termStartLabel"
    case tutorTermEndLabel          = "tutor.termEndLabel"
    case tutorCoverColour           = "tutor.coverColour"
    case tutorSectionDetails        = "tutor.section.details"
    case tutorSectionTerm           = "tutor.section.term"
    case tutorDiscardTitle          = "tutor.discard.title"
    case tutorDiscardBody           = "tutor.discard.body"
    case tutorDiscardConfirm        = "tutor.discard.confirm"
    case commonKeepEditing          = "common.keepEditing"
    case tutorColourBlue            = "tutor.colour.blue"
    case tutorColourTeal            = "tutor.colour.teal"
    case tutorColourRose            = "tutor.colour.rose"
    case tutorColourAmber           = "tutor.colour.amber"
    case tutorColourMint            = "tutor.colour.mint"
    case tutorColourCyan            = "tutor.colour.cyan"
    case tutorColourLime            = "tutor.colour.lime"
    case tutorColourSlate           = "tutor.colour.slate"
    case tutorEnrolmentModeLabel    = "tutor.enrolmentModeLabel"
    case tutorEnrolmentOpen         = "tutor.enrolmentOpen"
    case tutorEnrolmentCode         = "tutor.enrolmentCode"
    case tutorEnrolmentApproval     = "tutor.enrolmentApproval"
    case tutorSave                  = "tutor.save"
    case tutorSaving                = "tutor.saving"
    case tutorNameRequired          = "tutor.nameRequired"
    case tutorCodeRequired          = "tutor.codeRequired"
    case tutorRosterTitle           = "tutor.rosterTitle"
    case tutorRosterSearchPlaceholder = "tutor.rosterSearchPlaceholder"
    case tutorRosterEmptyTitle      = "tutor.rosterEmptyTitle"
    case tutorRosterEmptyBody       = "tutor.rosterEmptyBody"
    case tutorRosterNoMatch         = "tutor.rosterNoMatch"
    case tutorInviteStudent         = "tutor.inviteStudent"
    case tutorInviteNameLabel       = "tutor.inviteNameLabel"
    case tutorInviteNamePlaceholder = "tutor.inviteNamePlaceholder"
    case tutorAddStudent            = "tutor.addStudent"
    case tutorAddStudentSearchPlaceholder = "tutor.addStudentSearchPlaceholder"
    case tutorAddStudentEmpty       = "tutor.addStudentEmpty"
    case tutorAddStudentNoMatch     = "tutor.addStudentNoMatch"
    case tutorAddStudentAction      = "tutor.addStudentAction"
    case tutorAddStudentAlready     = "tutor.addStudentAlready"
    case tutorAddStudentInviteFallback = "tutor.addStudentInviteFallback"
    case tutorExportCSV             = "tutor.exportCSV"
    case tutorExportEmpty           = "tutor.exportEmpty"
    case tutorPendingBadge          = "tutor.pendingBadge"
    case tutorAtRiskBadge           = "tutor.atRiskBadge"
    case tutorLastActiveNever       = "tutor.lastActiveNever"
    case tutorLastActive            = "tutor.lastActive"
    case tutorStudentIdLabel        = "tutor.studentIdLabel"
    case tutorMasteryLabel          = "tutor.masteryLabel"
    case tutorMasteryValue          = "tutor.masteryValue"
    case tutorPublishTitle          = "tutor.publishTitle"
    case tutorPublishEmpty          = "tutor.publishEmpty"
    case tutorPublishDateLabel      = "tutor.publishDateLabel"
    case tutorNotifyStudents        = "tutor.notifyStudents"
    case tutorPublish               = "tutor.publish"
    case tutorPublishedHeading      = "tutor.publishedHeading"
    case tutorPublishedLive         = "tutor.publishedLive"
    case tutorPublishedScheduled    = "tutor.publishedScheduled"
    case tutorPublishedNone         = "tutor.publishedNone"
    case tutorReviewTitle           = "tutor.reviewTitle"
    case tutorReviewEmptyTitle      = "tutor.reviewEmptyTitle"
    case tutorReviewEmptyBody       = "tutor.reviewEmptyBody"
    case tutorReviewPendingCount    = "tutor.reviewPendingCount"
    case tutorFilterLowConfidence   = "tutor.filterLowConfidence"
    case tutorBulkApprove           = "tutor.bulkApprove"
    case tutorBulkApproveConfirmTitle = "tutor.bulkApproveConfirmTitle"
    case tutorBulkApproveConfirmBody  = "tutor.bulkApproveConfirmBody"
    case tutorConfidenceValue       = "tutor.confidenceValue"
    case tutorLowConfidenceBadge    = "tutor.lowConfidenceBadge"
    case tutorReviewDetailTitle     = "tutor.reviewDetailTitle"
    case tutorDraftHeading          = "tutor.draftHeading"
    case tutorSourceHeading         = "tutor.sourceHeading"
    case tutorApprove               = "tutor.approve"
    case tutorEditAndApprove        = "tutor.editAndApprove"
    case tutorReject                = "tutor.reject"
    case tutorRejectReasonLabel     = "tutor.rejectReasonLabel"
    case tutorRejectReasonPlaceholder = "tutor.rejectReasonPlaceholder"
    case tutorRejectReasonRequired  = "tutor.rejectReasonRequired"
    case tutorEditRequired          = "tutor.editRequired"
    case tutorApprovedBanner        = "tutor.approvedBanner"
    case tutorEditedBanner          = "tutor.editedBanner"
    case tutorRejectedBanner        = "tutor.rejectedBanner"
    case tutorPublishedTextHeading  = "tutor.publishedTextHeading"
    case tutorAnnounceTitle         = "tutor.announceTitle"
    case tutorAudienceLabel         = "tutor.audienceLabel"
    case tutorAudienceCourse        = "tutor.audienceCourse"
    case tutorAudienceGroup         = "tutor.audienceGroup"
    case tutorAudienceIndividual    = "tutor.audienceIndividual"
    case tutorAnnounceTitleLabel    = "tutor.announceTitleLabel"
    case tutorAnnounceTitlePlaceholder = "tutor.announceTitlePlaceholder"
    case tutorAnnounceBodyLabel     = "tutor.announceBodyLabel"
    case tutorAnnounceBodyPlaceholder = "tutor.announceBodyPlaceholder"
    case tutorTemplatesHeading      = "tutor.templatesHeading"
    case tutorTemplateNewMaterial   = "tutor.templateNewMaterial"
    case tutorTemplateDeadline      = "tutor.templateDeadline"
    case tutorTemplateEncouragement = "tutor.templateEncouragement"
    case tutorSendNow               = "tutor.sendNow"
    case tutorSchedule              = "tutor.schedule"
    case tutorSentBanner            = "tutor.sentBanner"
    case tutorScheduledBanner       = "tutor.scheduledBanner"
    case tutorTitleRequired         = "tutor.titleRequired"
    case tutorBodyRequired          = "tutor.bodyRequired"
    case tutorGradebookTitle        = "tutor.gradebookTitle"
    case tutorGradebookColumns      = "tutor.gradebookColumns"

    case tutorContentStudioTitle = "tutor.contentStudio.title"
    case tutorContentStudioMaterialLabel = "tutor.contentStudio.materialLabel"
    case tutorContentStudioGenerateSummary = "tutor.contentStudio.generateSummary"
    case tutorContentStudioGenerateFlashcards = "tutor.contentStudio.generateFlashcards"
    case tutorContentStudioGenerateQuiz = "tutor.contentStudio.generateQuiz"
    case tutorContentStudioGenerating = "tutor.contentStudio.generating"
    case tutorContentStudioSuccess = "tutor.contentStudio.success"
    case tutorContentStudioNoMaterials = "tutor.contentStudio.noMaterials"

    // MARK: F15 AI study companion (H01–H08)
    case coachTitle              = "coach.title"
    case coachHomeSubtitle       = "coach.homeSubtitle"
    case coachAskPlaceholder     = "coach.askPlaceholder"
    case coachAskFollowUp        = "coach.askFollowUp"
    case coachAsk                = "coach.ask"
    case coachScopeAll           = "coach.scopeAll"
    case coachScopeLabel         = "coach.scopeLabel"
    case coachScopePickerTitle   = "coach.scopePicker.title"
    case coachScopePickerBody    = "coach.scopePicker.body"
    case coachScopePickerEmpty   = "coach.scopePicker.empty"
    case coachNoSource           = "coach.noSource"
    case coachEmptyTitle         = "coach.emptyTitle"
    case coachEmptyBody          = "coach.emptyBody"
    case coachNewThread          = "coach.newThread"
    case coachHistoryTitle       = "coach.history.title"
    case coachHistoryShowMore    = "coach.history.showMore"
    case coachThinking           = "coach.thinking"
    case coachLevelLabel         = "coach.levelLabel"
    case coachLevelSimply        = "coach.levelSimply"
    case coachLevelStandard      = "coach.levelStandard"
    case coachLevelExam          = "coach.levelExam"
    case coachCitationsLabel     = "coach.citationsLabel"
    case coachRelevance          = "coach.relevance"
    case coachUngroundedBadge    = "coach.ungroundedBadge"
    case coachEngineLabel        = "coach.engineLabel"
    case coachHelpful            = "coach.helpful"
    case coachSourceTitle        = "coach.sourceTitle"
    case coachPassage            = "coach.passage"
    case coachOpenInViewer       = "coach.openInViewer"
    case coachSourceMissing      = "coach.sourceMissing"
    case coachPathTitle          = "coach.pathTitle"
    case coachPathSubtitle       = "coach.pathSubtitle"
    case coachPathAddAll         = "coach.pathAddAll"
    case coachPathAdded          = "coach.pathAdded"
    case coachPathEmpty          = "coach.pathEmpty"
    case coachStepRead           = "coach.stepRead"
    case coachStepFlashcards     = "coach.stepFlashcards"
    case coachStepQuiz           = "coach.stepQuiz"
    case coachStepReview         = "coach.stepReview"
    case coachMinutes            = "coach.minutes"
    case coachPathTotal          = "coach.pathTotal"
    case coachFeedbackTitle      = "coach.feedbackTitle"
    case coachFeedbackHelpful    = "coach.feedbackHelpful"
    case coachFeedbackReasons    = "coach.feedbackReasons"
    case coachReasonWrong        = "coach.reasonWrong"
    case coachReasonTooLong      = "coach.reasonTooLong"
    case coachReasonOffTopic     = "coach.reasonOffTopic"
    case coachReasonNotHelpful   = "coach.reasonNotHelpful"
    case coachFeedbackCommentLabel = "coach.feedbackCommentLabel"
    case coachFeedbackSubmit     = "coach.feedbackSubmit"
    case coachFeedbackThanks     = "coach.feedbackThanks"
    case coachUnavailableTitle   = "coach.unavailableTitle"
    case coachUnavailableBody    = "coach.unavailableBody"
    case coachUseOnDevice        = "coach.useOnDevice"
    case coachOnDevicePrivacyNote = "coach.onDevicePrivacyNote"
    case coachModeHeading        = "coach.mode.heading"
    case coachModeOnline         = "coach.mode.online"
    case coachModeOnDevice       = "coach.mode.onDevice"
    case coachModeOnlineNote     = "coach.mode.onlineNote"
    case coachModeOnDeviceNote   = "coach.mode.onDeviceNote"
    case coachModePassagesNote   = "coach.mode.passagesNote"
    case coachModeLockedNote     = "coach.mode.lockedNote"
    case coachPassagesIntro      = "coach.passages.intro"
    case coachPassagesLabel      = "coach.passages.label"

    // MARK: Tab bar (docs/03 §5, the student spine)
    case tabHome                 = "session.tab.home"
    case tabLibrary              = "session.tab.library"
    case tabStudy                = "session.tab.study"
    case tabProgress             = "session.tab.progress"
    case tabProfile              = "session.tab.profile"

    // MARK: Adopted with the F02 design-system components
    //
    //  The components taken from F02, `SFGreetingHeader`, `SFStreakChip`, `SFStudyToolsCard`,
    //  `SFAppleSignInSection` and `SFTabBar`'s Create menu, ship with their own copy. Those keys
    //  are declared here rather than left as bare strings so this branch keeps ONE `L10n` and one
    //  `Localizable.strings`: `tools/check-strings.py` and `L10nTests` still see the enum and the
    //  catalogue agree, and the screen code still never names a key as a raw string.

    case homeGreetingMorning          = "home.greeting.morning"
    case homeGreetingAfternoon        = "home.greeting.afternoon"
    case homeGreetingEvening          = "home.greeting.evening"
    case homeGreetingLate             = "home.greeting.late"
    case homeStartStreak              = "home.startStreak"
    case homeGroupPlan                = "home.group.plan"
    case homeGroupReview              = "home.group.review"
    case homeGroupStudyTools          = "home.group.studyTools"
    case homeQuickActionSpacedRepetition = "home.quickAction.spacedRepetition"
    case homeQuickActionBookmarks     = "home.quickAction.bookmarks"
    case homeQuickActionGroups        = "home.quickAction.groups"
    case sessionStudyToolsHeading     = "session.studyTools.heading"
    case signUpWithApple              = "auth.signUp.withApple"
    case signUpOrDivider              = "auth.signUp.orDivider"
    case tabCreate                    = "session.tab.create"
    case tabCreateAccessibility       = "session.tab.create.accessibility"
    case tabPendingAccessibilityValue = "session.tab.pendingValue"
    case tabStudyAskQuestion          = "session.tab.study.ask"
    case tabStudyQuizMe               = "session.tab.study.quiz"
    case tabStudyUpload               = "session.tab.study.upload"
    case appleSignInUnavailable       = "auth.signUp.appleUnavailable"
    case signUpFirstName              = "auth.signUp.firstName"
    case signUpLastName               = "auth.signUp.lastName"
    case signUpRolePrompt             = "auth.signUp.role.prompt"
    case signUpTutorNote              = "auth.signUp.role.tutorNote"
    case profileAcademicAllRequired   = "profile.academic.allRequired"
    case profileAcademicMajorPlaceholder = "profile.academic.majorPlaceholder"
    case profileAcademicStillNeeded   = "profile.academic.stillNeeded"
    case profileAcademicUniversityOther = "profile.academic.universityOther"
    case profileBackHint              = "profile.backHint"
    case profileLearningStyleStillNeeded = "profile.learningStyle.stillNeeded"
    case sessionExpiredNotice         = "session.expiredNotice"
    case profileBadgeCards            = "profile.badge.cards"
    case profileBadgeEarned           = "profile.badge.earned"
    case profileBadgeFirstImport      = "profile.badge.firstImport"
    case profileBadgeMastery          = "profile.badge.mastery"
    case profileBadgesEarned          = "profile.badges.earned"
    case profileBadgeSessions         = "profile.badge.sessions"
    case profileBadgesHeading         = "profile.badges.heading"
    case profileBadgeStreak           = "profile.badge.streak"
    case profileTeachingHeading       = "profile.teachingHeading"
    case profileTutorPendingTitle     = "profile.tutorPending.title"
    case profileTutorPendingWhileWaiting = "profile.tutorPending.whileWaiting"
    case sessionSignOutConfirmAction  = "session.signOut.confirmAction"
    case sessionSignOutConfirmBody    = "session.signOut.confirmBody"
    case sessionSignOutConfirmTitle   = "session.signOut.confirmTitle"
    case sessionSignOutCopiesBody     = "session.signOut.copiesBody"
    case sessionSignOutSectionHeading = "session.signOut.sectionHeading"
    case profileTutorPendingBody      = "profile.tutorPending.body"
    case profileTutorPendingLibrary   = "profile.tutorPending.library"
    case sessionSignOutRemoveCopies   = "session.signOut.removeCopies"
    case tutorKpiCourses              = "tutor.kpiCourses"
    case notificationPreferencesTitle = "notification.preferencesTitle"
    case profileTutorPendingStudy     = "profile.tutorPending.study"
    case libraryRecentlyDeleted       = "library.recentlyDeleted"
    case profileTutorPendingProgress  = "profile.tutorPending.progress"
    case tutorKpiPending              = "tutor.kpiPending"
    case homeCardsDueEmptyBody          = "home.cards.due.empty.body"
    case homeCardsDueEmptyTitle         = "home.cards.due.empty.title"
    case homeDueNow                     = "home.dueNow"
    case homeHeroBuildPlan              = "home.hero.buildPlan"
    case homeHeroDoneBody               = "home.hero.done.body"
    case homeHeroToday                  = "home.hero.today"
    case homeQuizzesEmptyBody           = "home.quizzes.empty.body"
    case homeQuizzesEmptyTitle          = "home.quizzes.empty.title"
    case homeResume                     = "home.resume"
    case homeStreakDayCount             = "home.streak.dayCount"
    case homeStreakDays                 = "home.streakDays"
    case homeStreakStudiedThisWeek      = "home.streak.studiedThisWeek"
    case importChoosePhoto              = "import.choosePhoto"
    case importFilingInto               = "import.filingInto"
    case importLinkHint                 = "import.linkHint"
    case importLinkInvalid              = "import.linkInvalid"
    case importLinkLabel                = "import.linkLabel"
    case importLinkPlaceholder          = "import.linkPlaceholder"
    case importLinkSubmit               = "import.linkSubmit"
    case importPhotoDefaultName         = "import.photo.defaultName"
    case importSourceLinkDetail         = "import.sourceLinkDetail"
    case importSourceLinkTitle          = "import.sourceLinkTitle"
    case importSourcePhotoDetail        = "import.source.photo.detail"
    case importSourcePhotoTitle         = "import.source.photo.title"
    case importSuccessTitle             = "import.success.title"
    case libraryFilterAny               = "library.filter.any"
    case libraryFilterSource            = "library.filter.source"
    case libraryFilterTitle             = "library.filter.title"
    case libraryTrashDaysLeftOne        = "library.trash.daysLeft.one"
    case libraryTrashDaysLeftOther      = "library.trash.daysLeft.other"
    case libraryTrashDeleteNow          = "library.trash.deleteNow"
    case libraryTrashDeleteNowConfirmMessage = "library.trash.deleteNowConfirmMessage"
    case libraryTrashDeleteNowConfirmTitle = "library.trash.deleteNowConfirmTitle"
    case libraryTrashEmptyBody          = "library.trash.emptyBody"
    case libraryTrashEmptyTitle         = "library.trash.emptyTitle"
    case libraryTrashRestore            = "library.trash.restore"
    case libraryTrashRestored           = "library.trash.restored"
    case libraryTrashTitle              = "library.trash.title"
    case materialActionSummaryDetail    = "material.action.summary.detail"
    case materialActionsTitle           = "material.actions.title"
    case materialBookmark               = "material.bookmark"
    case materialViewerCharacters       = "material.viewer.characters"
    case materialViewerText             = "material.viewer.text"
    case homeHeroOpenPlan               = "home.hero.openPlan"
    case importSuccessCharacters        = "import.success.characters"
    case libraryClearSearch             = "library.clearSearch"
    case libraryDeleteConfirmMessage    = "library.deleteConfirm.message"
    case libraryDeleteConfirmTitle      = "library.deleteConfirm.title"
    case libraryEmptyAction             = "library.emptyAction"
    case libraryFilterClear             = "library.filter.clear"
    case libraryFilterTag               = "library.filter.tag"
    case libraryInCloudA11y             = "library.inCloud.a11y"
    case libraryMore                    = "library.more"
    case libraryOnDevice                = "library.onDevice"
    case libraryRecentlyDeletedWithCount = "library.recentlyDeletedWithCount"
    case libraryRowMenu                 = "library.row.menu"
    case librarySortLabel               = "library.sort.label"
    case librarySortNewest              = "library.sort.newest"
    case librarySortTitle               = "library.sort.title"
    case materialGenerate               = "material.generate"
    case materialOpen                   = "material.open"
    case materialViewerLocalOnly        = "material.viewer.localOnly"
    case materialViewerPage             = "material.viewer.page"
    case importSuccessGenerate          = "import.success.generate"
    case libraryCoursesTitle            = "library.courses.title"
    case libraryDownload                = "library.download"
    case libraryInCloud                 = "library.inCloud"
    case importSuccessDone              = "import.success.done"
    case staffAudienceEveryone          = "notification.staff.everyone"
    case tabStudio                      = "session.tab.studio"
    case tabCourses                     = "session.tab.courses"
    case tabReview                      = "session.tab.review"
    // Admin tab bar (AdminTab): the admin's own tabs, not the student spine.
    case tabAdmin                       = "session.tab.admin"
    case tabUsers                       = "session.tab.users"
    case tabModeration                  = "session.tab.moderation"
    case tabBroadcast                   = "session.tab.broadcast"
    case homeCardsDueLabel              = "home.cards.due"
    case homeQuizzesLabel               = "home.quizzes.label"
    case homeContinueStudying           = "home.continueStudying"
    case homeHeroStart                  = "home.hero.start"
    case homeHeroStartHint              = "home.hero.start.hint"
    case homeSeeAll                     = "home.seeAll"
    case libraryCoursesDetailEmpty      = "library.courses.detail.empty"
    case libraryCoursesDetailHeading    = "library.courses.detail.heading"
    case libraryCoursesEmptyAction      = "library.courses.empty.action"
    case libraryCoursesEmptyBody        = "library.courses.empty.body"
    case libraryCoursesEmptyTitle       = "library.courses.empty.title"
    case libraryCoursesMaterialMany     = "library.courses.materialCount.many"
    case libraryCoursesMaterialOne      = "library.courses.materialCount.one"
    case libraryCoursesUnfiled          = "library.courses.unfiled"
    case materialActionCardsDetail      = "material.action.cards.detail"
    case materialActionQuizDetail       = "material.action.quiz.detail"
    case materialActionPlanDetail       = "material.action.plan.detail"
    case homeHeroProgress               = "home.hero.progress"
    // Home redesign — the two titled category rows and the two distinct Today empty states.
    // "Nothing scheduled" (a plan with no session today) and "All done" (every session finished)
    // are different facts and must never share a sentence.
    case homeCreateHeading              = "home.create.heading"
    case homeOrganiseHeading            = "home.organise.heading"
    case homeHeroAllDoneTitle           = "home.hero.allDone.title"
    case homeHeroAllDoneBody            = "home.hero.allDone.body"
    case homeHeroNoSessionsTitle        = "home.hero.noSessions.title"
    case homeHeroNoSessionsBody         = "home.hero.noSessions.body"
    // The one-line prompt under each Home action card's title (also its VoiceOver value).
    case homeActionUploadDetail         = "home.action.upload.detail"
    case homeActionSummariseDetail      = "home.action.summarise.detail"
    case homeActionQuizzesDetail        = "home.action.quizzes.detail"
    case homeActionPlanDetail           = "home.action.plan.detail"
    case homeActionCoursesDetail        = "home.action.courses.detail"
    case homeActionFoldersDetail        = "home.action.folders.detail"
    case homeActionSearchDetail         = "home.action.search.detail"
    case homeActionCollectionsDetail    = "home.action.collections.detail"
    case homeActionGroupsDetail         = "home.action.groups.detail"
    case homeActionRecallDetail         = "home.action.recall.detail"
    case homeActionCalendarDetail       = "home.action.calendar.detail"
    case materialActionsNote            = "material.actions.note"

    /// Editing a material's own fields — the pencil action, the sheet and its fields.
    case materialEditAction        = "material.edit.action"
    case materialEditTitle         = "material.edit.title"
    case materialEditTitleField    = "material.edit.titleField"
    case materialEditTitlePlaceholder = "material.edit.titlePlaceholder"
    case materialEditTitleRequired = "material.edit.titleRequired"
    case materialEditTags          = "material.edit.tags"
    case materialEditTagsPlaceholder = "material.edit.tagsPlaceholder"
    case materialEditTagsHint      = "material.edit.tagsHint"
    case materialEditCourse        = "material.edit.course"
    case materialEditCoursePlaceholder = "material.edit.coursePlaceholder"
    case materialEditCourseHint    = "material.edit.courseHint"
    case materialEditSave          = "material.edit.save"
    case materialEditSaving        = "material.edit.saving"
    case libraryFilter                  = "library.filter"
    case notificationAchievementBody    = "notification.achievementBody"
    case notificationAchievementTitle   = "notification.achievementTitle"
    case notificationGroupActivityBody  = "notification.groupActivityBody"
    case notificationQuizDueBody        = "notification.quizDueBody"
    case notificationScheduledEmptyTitle = "notification.scheduledEmptyTitle"
    case notificationScheduledFooter    = "notification.scheduledFooter"
    case notificationScheduledTitle     = "notification.scheduledTitle"
    case staffAudience                  = "notification.staff.audience"
    case staffClearAudience             = "notification.staff.clearAudience"
    case staffConfirmBody               = "notification.staff.confirmBody"
    case staffConfirmTitle              = "notification.staff.confirmTitle"
    case staffConfirmTitleFor           = "notification.staff.confirmTitleFor"
    case staffMessage                   = "notification.staff.message"
    case staffNeedAudience              = "notification.staff.needAudience"
    case staffNeedMessage               = "notification.staff.needMessage"
    case staffNeedTitle                 = "notification.staff.needTitle"
    case staffOneRecipient              = "notification.staff.oneRecipient"
    case staffRecipientCount            = "notification.staff.recipientCount"
    case staffRecipients                = "notification.staff.recipients"
    case staffSendButton                = "notification.staff.sendButton"
    case staffSent                      = "notification.staff.sent"
    case notificationScheduledEmptyBody = "notification.scheduledEmptyBody"
    case staffSpecificUser              = "notification.staff.specificUser"
    case staffTitlePlaceholder          = "notification.staff.titlePlaceholder"
    case staffMessagePlaceholder        = "notification.staff.messagePlaceholder"
    case staffSearchUsers               = "notification.staff.searchUsers"
    case staffSearchUsersPlaceholder    = "notification.staff.searchUsersPlaceholder"
    case staffNoUsersFound              = "notification.staff.noUsersFound"
    case staffUserMatchCount            = "notification.staff.userMatchCount"
    case staffShowMoreUsers             = "notification.staff.showMoreUsers"
    case staffGroups                    = "notification.staff.groups"
    case notificationScheduledCancel    = "notification.scheduledCancel"
    case staffMessageCounterA11y        = "notification.staff.messageCounterA11y"
    case staffSend                      = "notification.staff.send"
    case notificationEmptyReminders     = "notification.empty.reminders"
    case notificationEmptyRemindersDetail = "notification.empty.reminders.detail"
    case notificationEmptyQuiz          = "notification.empty.quiz"
    case notificationEmptyQuizDetail    = "notification.empty.quiz.detail"
    case notificationEmptyGroups        = "notification.empty.groups"
    case notificationEmptyGroupsDetail  = "notification.empty.groups.detail"
    case notificationEmptyAnnouncements = "notification.empty.announcements"
    case notificationEmptyAnnouncementsDetail = "notification.empty.announcements.detail"
    case notificationEmptyFooter        = "notification.empty.footer"
    case tutorCourseEnds                    = "tutor.courseEnds"
    case tutorCoursesActive                 = "tutor.courses.active"
    case tutorCoursesFilterAccessibility    = "tutor.courses.filter.accessibility"
    case tutorCoursesSearchPrompt           = "tutor.courses.searchPrompt"
    case tutorHeroNoCoursesTitle            = "tutor.hero.noCoursesTitle"
    case tutorNoArchivedTitle               = "tutor.noArchived.title"
    case tutorSearchNothingTitle            = "tutor.searchNothing.title"
    case tutorCoursesArchived               = "tutor.courses.archived"
    case tutorNoArchivedBody                = "tutor.noArchived.body"
    case tutorSearchNothingBody             = "tutor.searchNothing.body"
    case tutorAllReviewedTitle              = "tutor.allReviewed.title"
    case tutorReviewAll                     = "tutor.reviewAll"
    case tutorFilterHidItems                = "tutor.filterHidItems"
    case tutorLowConfidenceShort            = "tutor.lowConfidenceShort"
    case tutorReviewApproveAll              = "tutor.review.approveAll"
    case tutorReviewBulkConfirmCount        = "tutor.review.bulkConfirmCount"
    case tutorReviewBulkConfirmLow          = "tutor.review.bulkConfirmLow"


}

// MARK: - Resolution

extension L10n {

    /// The translated string, resolved from the main bundle.
    ///
    /// `NSLocalizedString` rather than `String(localized:)`: the latter depends on
    /// compile-time string extraction, and this project's catalogue is a plain
    /// `.strings` file that `tools/check-strings.py` validates. Resolving the same way
    /// in code and in the gate keeps the two honest about each other.
    var string: String {
        NSLocalizedString(rawValue, comment: "")
    }

    /// The translated string with format arguments applied.
    ///
    /// - Warning: `String(format:)` does not type-check its arguments. `%@` given an
    ///   `Int` is a runtime crash, not a compile error, which is why
    ///   `tools/check-strings.py` verifies that every language uses the same
    ///   placeholder types as English. Passing the wrong type still compiles here; the
    ///   catalogue gate is what catches the language-drift half of that risk.
    func string(_ arguments: CVarArg...) -> String {
        String(format: NSLocalizedString(rawValue, comment: ""), arguments: arguments)
    }
}

