#!/usr/bin/env bash
# check-lane.sh - verify that the current branch and diff stay inside ONE member's lane.
#
# WHY THIS EXISTS
#   The tutor requires branch-based work with meaningful commits. Three members will
#   run AI agents against this repo at the same time. Two failure modes are predictable
#   and both are expensive: an agent committing to `main`/`develop`, and an agent
#   editing a file that belongs to someone else, which then conflicts on merge.
#
#   Documentation alone prevents neither. This does. It is the same reasoning behind
#   tools/commit.sh (docs/12 section 3.1: "a rule that can be silently bypassed is not
#   a rule").
#
# WHAT IT CHECKS
#   1. The branch is not main or develop.
#   2. The branch name matches the member's allowed feature prefixes.
#   3. Every changed file is inside the member's lane, is a declared SHARED file, or is
#      a NEW file the member is creating.
#   4. Anything in the FORBIDDEN list is refused outright.
#
# USAGE
#   bash tools/check-lane.sh M2        # Mohammed
#   bash tools/check-lane.sh M3        # Tasbeeh
#   bash tools/check-lane.sh M4        # Shahad
#   bash tools/check-lane.sh M5        # Fatema
#   bash tools/check-lane.sh owner                        # M1: the project-level lane + F01/F02/F14
#   bash tools/check-lane.sh owner --allow-protected      # M1 hotfix: also permits main/develop
#
# The `owner` form is the only one that permits main/develop, and only with the explicit
# --allow-protected flag, which prints OWNER BYPASS first. It exists for the owner hotfix path
# in docs/12 §3.1 (decision D26 in docs/09) and it never relaxes a member's refusal.
#
# Exit 0 = safe to commit and push. Exit 1 = stop and fix.

set -uo pipefail
cd "$(git rev-parse --show-toplevel)"

red() { printf '\033[31m%s\033[0m\n' "$1"; }
grn() { printf '\033[32m%s\033[0m\n' "$1"; }
ylw() { printf '\033[33m%s\033[0m\n' "$1"; }
hdr() { printf '\033[36m%s\033[0m\n' "$1"; }

MEMBER=""
ALLOW_PROTECTED=0
for arg in "$@"; do
  case "$arg" in
    --allow-protected) ALLOW_PROTECTED=1 ;;
    M1|M2|M3|M4|M5|owner|OWNER) MEMBER="$arg" ;;
    *) red "unknown argument '$arg'"; exit 2 ;;
  esac
done

case "$MEMBER" in
  M1|owner|OWNER) MEMBER=owner ;;
  M2|M3|M4|M5) ;;
  *) red "usage: bash tools/check-lane.sh M2|M3|M4|M5|owner [--allow-protected]"
     printf "  M2|M3|M4|M5        a member's lane, protected branches refused\n"
     printf '  owner               M1: the project-level lane plus F01/F02/F14 files\n'
     printf '  owner --allow-protected  also permits main/develop, for an owner hotfix\n'
     exit 2 ;;
esac

# ── lane definitions ────────────────────────────────────────────────────
# TOUCH  : existing files this member may MODIFY. Kept tight on purpose.
# NEW    : directory prefixes where this member may ADD new files.
# OWNED  : directory prefixes the member owns outright, modify or add. Used only
#          for the owner (M1), whose lane is the project level rather than the app.
# SHARED : may be modified only under the shared-file protocol below.

OWNED_DIRS=()
# DIRS is the same idea for a member: the directories that member owns outright - existing files
# and new ones alike. This is NOT a new rule. docs/14 §2 and CONTRIBUTING §3.2 have described each
# member's lane as a set of directories since the handover; the guard simply never implemented it,
# so on 22 Oct 2026 an audit of the tracked tree found **167 of the 394 app files were in no lane
# at all** and could not be modified by anybody - including the three files M5's own TODOs point
# at, and `Core/Scheduling/SpacedRepetition.swift`, which M2's own starter brief tells him to edit.
DIRS=()
# Files and directories CARVED OUT of a DIRS prefix, because another member owns them by name.
# One visible list, so the exception is declared rather than implied by list order.
CARVE_OUTS=(
  # M3 - F07's tutor metrics, inside M2's Core/Tutor/
  "ios/StudyForge/StudyForge/Core/Tutor/CohortSnapshot.swift"
  # M2 - F15's admin config, inside M4's Core/Admin/
  "ios/StudyForge/StudyForge/Core/Admin/AIConfiguration.swift"
  # M5 - F16, inside M4's Features/Groups/
  "ios/StudyForge/StudyForge/Features/Groups/GroupChatView.swift"
  "ios/StudyForge/StudyForge/Features/Groups/GroupChatViewModel.swift"
  "ios/StudyForge/StudyForge/Features/Groups/Moderation/"
)
OWNER_MODE=0
# 0 = feature lane · 1 = every feature, test and doc. Set per member in the case block below.
# It also relaxes FORBIDDEN_RE and lifts the carve-out veto, for that member alone.
PROJECT_WIDE=0

case "$MEMBER" in
  owner) NAME="Saleh Abdulla (repository owner)"; ID=202300540; WHO=owner
      OWNER_MODE=1
      FEATURES="F01 F02 F14 + the project level (docs, deliverables, tools, research)"
      BRANCH_RE='^(feat/F(01|02|14)-|fix/|docs/|chore/|release/)'
      # The owner's lane is everything that is not a member's app code: the planning
      # docs, the deliverables, the tooling and the evidence, plus F01/F02/F14 files.
      OWNED_DIRS=(
        "docs/"
        "deliverables/"
        "tools/"
        "research/"
        # The backend is the owner's, and only the owner's. docs/10 §4 assigns M1 the
        # Firebase project and the rules skeleton in S0, and the security audit plus rules
        # re-test in S5 - so it cannot be off limits to the one person the plan gives it to.
        # It stays FORBIDDEN for M2–M5, who never need it: their work is in `ios/`, and the
        # emulator means they can run and test everything locally without the project.
        "backend/"
        ".github/"
        "CONTRIBUTING.md"
        "README.md"
        ".gitignore"
        ".mailmap"
        ".vscode/"
        "skills-lock.json"
        "ios/StudyForge/StudyForge/Core/Auth/"
        "ios/StudyForge/StudyForge/Core/Config/"
        "ios/StudyForge/StudyForge/Core/Localisation/"
        "ios/StudyForge/StudyForge/Core/Materials/"
        "ios/StudyForge/StudyForge/Core/Notifications/"
        "ios/StudyForge/StudyForge/Core/Profile/"
        "ios/StudyForge/StudyForge/Core/Search/"
        "ios/StudyForge/StudyForge/Core/State/"
        "ios/StudyForge/StudyForge/Features/Auth/"
        "ios/StudyForge/StudyForge/Features/Library/"
        "ios/StudyForge/StudyForge/Features/Notifications/"
        "ios/StudyForge/StudyForge/Features/Onboarding/"
        "ios/StudyForge/StudyForge/Features/Profile/"
        "ios/StudyForge/StudyForge/Features/ProfileEdit/"
        "ios/StudyForge/StudyForge/Features/ProfileSetup/"
        "ios/StudyForge/StudyForge/Features/Search/"
        "ios/StudyForge/StudyForge/Features/DesignSystemGallery/"
        # The app-level and cross-cutting files no feature owns: the app entry point and router,
        # the design system, the resource bundle and the preview assets. They were in no lane
        # either, and they belong to the project level rather than to any one feature.
        "ios/StudyForge/StudyForge/App/"
        "ios/StudyForge/StudyForge/DesignSystem/"
        "ios/StudyForge/StudyForge/Features/AISpike/"
        "ios/StudyForge/StudyForge/Preview Content/"
        # The two .strings files inside Resources/ stay SHARED for the members; the owner holds
        # the rest of the bundle, which is assets and the .stringsdict files.
        "ios/StudyForge/StudyForge/Resources/"
        # 1 Dec 2026 — F01–F17 app code. The owner must keep repository-wide access to every
        # feature (docs/24 OWN-13); without this line he could not edit F04–F07, F09–F13 or
        # F15–F17 at all. The granular entries above predate it and stay as history.
        "ios/StudyForge/StudyForge/"
        "ios/StudyForge/StudyForgeTests/"
      )
      TOUCH=(
        "ios/StudyForge/StudyForge/Core/ContentHash.swift"
        # The Tier-1 cloud AI provider, written by the owner on 27–28 Oct 2026. A NEW file inside
        # M2's Core/AI/ - not an edit to any of his five files, so there is nothing of his to
        # collide with; M2 has no cloud-provider work in his lane brief (docs/TODO-M2); and the app
        # needs a path off the mock AI before the VIVA.
        #
        # It arrives as its OWN change on `develop`, not inside the pull request it protects:
        # `check-commits.sh` resolves LANE_GUARD through `rules_file` (line 112), so under
        # `--rules-ref` it is the BASE branch's guard that judges the checkout. An entry added
        # inside the pull request it protects therefore has no effect on that pull request.
        #
        # MEASURED, not assumed - PR #131 stayed OUT OF LANE on this file with the entry present
        # in its own branch, and went green only once this landed. Re-measured 3 Dec 2026 on F06's
        # range: the same commits report "inside its lane" with
        # `--rules-ref origin/chore/lane-1dec-allocation` and OUT OF LANE / FORBIDDEN with
        # `--rules-ref origin/develop`. That property is what stops a member relaxing the rule
        # that judges them, so it is a feature to work with rather than around.
        #
        # ONE NUANCE, so the sentence above is not over-read: running `bash tools/check-lane.sh`
        # BY HAND executes the checkout's own copy - that is simply how the script is written -
        # and only `check-commits.sh` takes the guard from `--rules-ref`. A member's manual run
        # therefore reports the OLD policy until their branch merges the base, while CI already
        # judges by the base. Both are true at once; for a pull request, the base decides.
        #
        # Same shape as M2's Coach entries below: a file no lane covered, with nobody able to land
        # it legitimately. Revertible by deleting these lines - the code is finished and tested
        # either way (`StudyForgeTests/GeminiCloudProviderTests.swift`, 13 tests), and if the team
        # would rather M2 owned the file, moving it to his branch is the whole of the fix.
        "ios/StudyForge/StudyForge/Core/AI/GeminiCloudProvider.swift"
        # `ios/README.md` is the iOS half's STATUS TABLE, not a member's feature: whether the
        # 962-test figure is true is a project-level claim, and it is the file docs/21 C1 asks
        # the owner to keep accurate. Recorded here by the same rule as the Gemini provider
        # above - a declared exception with the reason beside it, not a widened lane.
        "ios/README.md"

      )
      NEW=() ;;
  M2) NAME="Mohammed Almadhoon"; ID=202401702; WHO=mohammed
      FEATURES="F03 F04 F11 F15"
      # 1 Dec 2026 allocation (docs/02 §2.3). F05 is no longer his, but `05` stays in BRANCH_RE and
      # `Core|Features/Quizzes/` stay in DIRS: PR #170 is open on them. Revocation is a separate
      # proposal, not this change.
      BRANCH_RE='^feat/F(03|04|05|11|15)-'
      # The directories M2 owns outright - existing files and new ones alike (docs/02 §2). These
      # are the modules his five features live in. `Core/Tutor/` is his F11 area except
      # `CohortSnapshot.swift`, which is F07's and is carved out for M3 above.
      DIRS=(
        "ios/StudyForge/StudyForge/Core/AI/"
        "ios/StudyForge/StudyForge/Core/Flashcards/"
        "ios/StudyForge/StudyForge/Core/Quizzes/"
        "ios/StudyForge/StudyForge/Core/Scheduling/"
        "ios/StudyForge/StudyForge/Core/Summaries/"
        "ios/StudyForge/StudyForge/Core/Tutor/"
        "ios/StudyForge/StudyForge/Features/Flashcards/"
        "ios/StudyForge/StudyForge/Features/Quizzes/"
        "ios/StudyForge/StudyForge/Features/Summaries/"
        "ios/StudyForge/StudyForge/Features/Tutor/"
      )
      TOUCH=(
        "ios/StudyForge/StudyForge/Core/AI/PromptTemplates.swift"
        "ios/StudyForge/StudyForge/Core/AI/AITier.swift"
        "ios/StudyForge/StudyForge/Core/AI/AIRouter.swift"
        "ios/StudyForge/StudyForge/Core/AI/AIProvider.swift"
        "ios/StudyForge/StudyForge/Core/AI/OnDeviceProvider.swift"
        # F15 retrieval + generation layer (docs/02 §5: M2 owns what the model is allowed to see).
        # These were missing from every lane until 17 Oct 2026 - including LocalRetrievalService,
        # which then broke the build on stable Xcode with nobody able to fix it legitimately.
        "ios/StudyForge/StudyForge/Core/Coach/RetrievalService.swift"
        "ios/StudyForge/StudyForge/Core/Coach/LocalRetrievalService.swift"
        "ios/StudyForge/StudyForge/Core/Coach/Embedding.swift"
        "ios/StudyForge/StudyForge/Core/Coach/TextChunk.swift"
        "ios/StudyForge/StudyForge/Core/Coach/Citation.swift"
        # F15's screens 73-76, 79 and 80 are M2's (docs/02 §5, docs/03 §H), so the Coach UI that
        # renders them is his too. `Features/Coach/` was in NO lane at all until 22 Oct 2026 -
        # the same defect as the two notes above and M5's two chat files: the feature was split,
        # the screens were assigned by name, and nobody was given the files that draw them.
        "ios/StudyForge/StudyForge/Features/Coach/CoachHomeView.swift"
        "ios/StudyForge/StudyForge/Features/Coach/CoachHomeViewModel.swift"
        "ios/StudyForge/StudyForge/Features/Coach/CoachChatView.swift"
        "ios/StudyForge/StudyForge/Features/Coach/CoachChatViewModel.swift"
        "ios/StudyForge/StudyForge/Features/Coach/CitationSheetView.swift"
        "ios/StudyForge/StudyForge/Core/Admin/AIConfiguration.swift"
        "ios/StudyForge/StudyForge/Features/Flashcards/FlashcardReviewViewModel.swift"
        "ios/StudyForge/StudyForge/Features/Flashcards/FlashcardReviewView.swift"
        "ios/StudyForge/StudyForge/Features/Flashcards/FlashcardGenerateViewModel.swift"
        "ios/StudyForge/StudyForgeTests/AIRouterTests.swift"
        "ios/StudyForge/StudyForgeTests/AIVocabularyTests.swift"
        "ios/StudyForge/StudyForgeTests/FlashcardReviewViewModelTests.swift"
        "ios/StudyForge/StudyForgeTests/FlashcardGenerateViewModelTests.swift"
        "ios/StudyForge/StudyForgeTests/SummaryFlowViewModelTests.swift"
        # F03's entry point is the library's summarise sheet, so F03 is the feature that has to
        # change this file - the same rule that handed M5 the two GroupChat files. The change is
        # one line (`SummaryFlowView` -> `SummaryScreensView`, commit 48999d5 on
        # feat/F03-AI-SUMMARY) and M2's handover file never named `Features/Library/` as off
        # limits, so `check-lane.sh M2` was failing him on a seam the lane map had left unowned.
        # The owner keeps the rest of `Features/Library/` (F02); an edit here from either side is
        # rebased before it is pushed, never forced.
        "ios/StudyForge/StudyForge/Features/Library/MaterialLibraryView.swift"
        # 1 Dec 2026 — F11 test files. These nine EXIST, so `StudyForgeTests/` under NEW (which
        # only admits files absent at BASE) does not cover them. CourseCatalogueStoreTests was in
        # no lane at all before this change.
        "ios/StudyForge/StudyForgeTests/CourseStoreTests.swift"
        "ios/StudyForge/StudyForgeTests/CourseCatalogueStoreTests.swift"
        "ios/StudyForge/StudyForgeTests/CourseDetailViewModelTests.swift"
        "ios/StudyForge/StudyForgeTests/CourseEditorViewModelTests.swift"
        "ios/StudyForge/StudyForgeTests/AnnouncementComposeViewModelTests.swift"
        "ios/StudyForge/StudyForgeTests/GradebookExporterTests.swift"
        "ios/StudyForge/StudyForgeTests/ReviewItemTests.swift"
        "ios/StudyForge/StudyForgeTests/ReviewWorkflowViewModelTests.swift"
        "ios/StudyForge/StudyForgeTests/TutorDashboardViewModelTests.swift"
      )
      NEW=(
        "ios/StudyForge/StudyForge/Core/AI/"
        "ios/StudyForge/StudyForge/Features/Flashcards/"
        "ios/StudyForge/StudyForge/Features/Summaries/"
        "ios/StudyForge/StudyForge/Features/Quizzes/"
        "ios/StudyForge/StudyForge/Features/Tutor/"
        "ios/StudyForge/StudyForgeTests/"
      ) ;;
  M3) NAME="Tasbeeh Saeed"; ID=202305409; WHO=tasbeeh
      FEATURES="F06 F07 F13 F15"
      # 1 Dec 2026 — PROJECT-WIDE access restored on `develop` (docs/02 §2.3, docs/24 OWN-14).
      # It exists on feat/ios-native-polish but was missing here, so on this base she could edit
      # only her six modules. ACCESS only: implementation ownership stays F06/F07/F13/F15 and
      # FEATURES above is what the banner prints. The pattern is widened for the same reason.
      # Project-wide access from PR #173. Feature ownership stays in FEATURES.
      PROJECT_WIDE=1
      BRANCH_RE='^(feat/F(0[1-9]|1[0-7])-|fix/|docs/|chore/|release/)'
      # M3's own modules (docs/02 §2): the planner and the wizard, progress, payments and
      # subscription. `Core/Payments/` mattered most - all seventeen of its files existed and none
      # of them was in her lane, so the F13 work her brief describes could not be started.
      DIRS=(
        # Project-wide grant, 1 Dec 2026. Added to DIRS, not OWNED_DIRS, because the DIRS branch
        # is the one that runs for a member lane.
        "ios/StudyForge/StudyForge/"
        "ios/StudyForge/StudyForgeTests/"
        "docs/"
        "deliverables/"
        "tools/"
        "backend/"
        "ios/StudyForge/StudyForge/Core/Payments/"
        "ios/StudyForge/StudyForge/Core/Planning/"
        "ios/StudyForge/StudyForge/Core/Progress/"
        "ios/StudyForge/StudyForge/Features/Progress/"
        "ios/StudyForge/StudyForge/Features/StudyPlan/"
        "ios/StudyForge/StudyForge/Features/Subscription/"
      )
      TOUCH=(
        # F15 planner + router integration (docs/02 §5: M3 owns what the student should do next).
        # Missing from every lane until 17 Oct 2026, same as M2's half above.
        "ios/StudyForge/StudyForge/Core/Coach/CoachPlanningService.swift"
        "ios/StudyForge/StudyForge/Core/Coach/CoachService.swift"
        "ios/StudyForge/StudyForge/Core/Coach/CoachStore.swift"
        "ios/StudyForge/StudyForge/Core/Coach/CoachThread.swift"
        "ios/StudyForge/StudyForge/Core/Coach/FileCoachStore.swift"
        "ios/StudyForge/StudyForge/Core/Coach/InMemoryCoachStore.swift"
        "ios/StudyForge/StudyForge/Core/Coach/AnswerFeedback.swift"
        # F15 screen 77 (`77_Coach_StudyPath_Recommended_{M3}`, docs/03 §H) is M3's, and so is the
        # "Add all to plan" integration behind it: it writes into F06's `StudyPlanStore`, which is
        # hers. Both files were in NO lane at all until 22 Oct 2026 - found by M3 in a read-only
        # audit - so the screen the inventory names her as the owner of could not be implemented
        # or tested legitimately.
        "ios/StudyForge/StudyForge/Features/Coach/StudyPathView.swift"
        "ios/StudyForge/StudyForge/Features/Coach/StudyPathViewModel.swift"
        "ios/StudyForge/StudyForge/Core/Planning/StudyPlan.swift"
        "ios/StudyForge/StudyForge/Core/Planning/StudyPlanner.swift"
        "ios/StudyForge/StudyForge/Core/Planning/StudyPlanStore.swift"
        "ios/StudyForge/StudyForge/Core/Planning/FileStudyPlanStore.swift"
        "ios/StudyForge/StudyForge/Core/Planning/InMemoryStudyPlanStore.swift"
        "ios/StudyForge/StudyForge/Core/Tutor/CohortSnapshot.swift"
        "ios/StudyForge/StudyForge/Features/StudyPlan/StudyPlanWizardView.swift"
        "ios/StudyForge/StudyForge/Features/StudyPlan/StudyPlanWizardViewModel.swift"
        "ios/StudyForge/StudyForge/Features/StudyPlan/StudyPlanViewModel.swift"
        "ios/StudyForge/StudyForge/Features/StudyPlan/StudySessionDetailView.swift"
        "ios/StudyForge/StudyForge/Features/Home/SignedInHomeView.swift"
        "ios/StudyForge/StudyForge/Features/Progress/ProgressDashboardView.swift"
        "ios/StudyForge/StudyForgeTests/StudyPlannerTests.swift"
        "ios/StudyForge/StudyForgeTests/NotificationViewModelTests.swift"
        "ios/StudyForge/StudyForgeTests/CohortSnapshotTests.swift"
        # F13's AI-allowance behaviour. `Core/AI/AICostGovernor.swift` is M2's, but the daily
        # budget RESET is what the paywall's ONE enforced limit rests on (R25, docs/09 §1), so the
        # test file is M3's. Added 28 Oct 2026 at M3's request, after she found this file in NO
        # lane at all - which meant the test named by her own TODO could not be written by anyone,
        # and she had to invent a differently-named suite to stay compliant.
        "ios/StudyForge/StudyForgeTests/AICostGovernorTests.swift"
      )
      NEW=(
        # Screen 78 (`78_Coach_QuizMe_Voice_{M3}`, docs/03 §H, P2) does not exist yet; when it is
        # built it lands here. Every other screen in `Features/Coach/` already has its file, and
        # those files are M2's (see his TOUCH above), so a NEW file in this directory is screen 78's.
        "ios/StudyForge/StudyForge/Features/Coach/"
        "ios/StudyForge/StudyForge/Core/Planning/"
        "ios/StudyForge/StudyForge/Core/Payments/"
        "ios/StudyForge/StudyForge/Features/StudyPlan/"
        "ios/StudyForge/StudyForge/Features/Progress/"
        "ios/StudyForge/StudyForge/Features/Subscription/"
        "ios/StudyForge/StudyForgeTests/"
      ) ;;
  M4) NAME="Shahad Ashoor"; ID=202305767; WHO=shahad
      FEATURES="F08 F09 F10"
      # 1 Dec 2026 allocation (docs/02 §2.3). `12` stays in BRANCH_RE and the Admin dirs stay in
      # DIRS — her F12 ownership is historical and is not revoked here.
      BRANCH_RE='^feat/F(08|09|10|12)-'
      # M4's own modules (docs/02 §2). `Features/Groups/` is his F09 area except the two chat
      # files and `Moderation/`, which are F16's and are carved out for M5 above; `Core/Groups/`
      # top-level files stay listed in TOUCH below for the same reason.
      DIRS=(
        "ios/StudyForge/StudyForge/Core/Admin/"
        "ios/StudyForge/StudyForge/Core/Bookmarks/"
        "ios/StudyForge/StudyForge/Core/Folders/"
        "ios/StudyForge/StudyForge/Features/Admin/"
        "ios/StudyForge/StudyForge/Features/Bookmarks/"
        "ios/StudyForge/StudyForge/Features/Folders/"
        "ios/StudyForge/StudyForge/Features/Groups/"
      )
      TOUCH=(
        "ios/StudyForge/StudyForge/Core/Groups/StudyGroup.swift"
        "ios/StudyForge/StudyForge/Core/Groups/LiveQuizSession.swift"
        "ios/StudyForge/StudyForge/Core/Groups/GroupStore.swift"
        "ios/StudyForge/StudyForge/Core/Groups/FileGroupStore.swift"
        "ios/StudyForge/StudyForge/Core/Groups/InMemoryGroupStore.swift"
        "ios/StudyForge/StudyForge/Core/Bookmarks/BookmarkStore.swift"
        "ios/StudyForge/StudyForge/Core/Bookmarks/FileBookmarkStore.swift"
        "ios/StudyForge/StudyForge/Core/Bookmarks/InMemoryBookmarkStore.swift"
        "ios/StudyForge/StudyForge/Core/Bookmarks/BookmarkCollection.swift"
        "ios/StudyForge/StudyForge/Features/Groups/LiveQuizView.swift"
        "ios/StudyForge/StudyForge/Features/Groups/LiveQuizViewModel.swift"
        "ios/StudyForge/StudyForge/Features/Groups/GroupDetailView.swift"
        "ios/StudyForge/StudyForge/Features/Admin/AdminDashboardView.swift"
        "ios/StudyForge/StudyForgeTests/BookmarkStoreTests.swift"
        "ios/StudyForge/StudyForgeTests/BookmarkViewModelTests.swift"
        "ios/StudyForge/StudyForgeTests/GroupViewModelTests.swift"
        "ios/StudyForge/StudyForgeTests/GroupStoreTests.swift"
        "ios/StudyForge/StudyForgeTests/AdminTests.swift"
      )
      NEW=(
        "ios/StudyForge/StudyForge/Core/Groups/"
        "ios/StudyForge/StudyForge/Core/Bookmarks/"
        "ios/StudyForge/StudyForge/Core/Folders/"
        "ios/StudyForge/StudyForge/Features/Groups/"
        "ios/StudyForge/StudyForge/Features/Folders/"
        "ios/StudyForge/StudyForge/Features/Bookmarks/"
        "ios/StudyForge/StudyForge/Features/Admin/"
        "ios/StudyForge/StudyForgeTests/"
      ) ;;
  M5) NAME="Fatema Ghareeb"; ID=202304804; WHO=fatema
      FEATURES="F05 F12 F16 F17"
      # 1 Dec 2026 allocation (docs/02 §2.3). `04` is kept in the pattern although F04 returned to
      # M2: BRANCH_RE only warns, and her F04 branches stay comparable rather than flagged.
      BRANCH_RE='^feat/F(04|05|12|16|17)-'
      # M5's own modules (docs/02 §2). This is the fix that mattered most to her: her five open
      # TODOs live in `Core/Recall/RecallQueue.swift`, `RecallSettings.swift` and
      # `Core/Groups/Moderation/GroupModeration.swift`, all three of which EXISTED and appeared in
      # her lane only under NEW - and NEW means "does not exist yet", so the guard refused every
      # one of them. She could not have started.
      DIRS=(
        # F12 (admin) — present on the polish base, MISSING here. Added 1 Dec 2026.
        "ios/StudyForge/StudyForge/Core/Admin/"
        # F04 — RETAINED, not current ownership. Kept so nothing approved is revoked mid-flight.
        "ios/StudyForge/StudyForge/Core/Flashcards/"
        # F05 (transferred to M5, 1 Dec 2026). Without this she could not open a single EXISTING
        # quiz file: F05 appeared for her only under NEW, which admits files absent at BASE.
        "ios/StudyForge/StudyForge/Core/Quizzes/"
        "ios/StudyForge/StudyForge/Core/Recall/"
        "ios/StudyForge/StudyForge/Core/Groups/Moderation/"
        # F12 (admin) — screens. Added 1 Dec 2026, see above.
        "ios/StudyForge/StudyForge/Features/Admin/"
        # F04 — RETAINED (see Core/Flashcards/ above).
        "ios/StudyForge/StudyForge/Features/Flashcards/"
        # F05 — screens, see Core/Quizzes/ above.
        "ios/StudyForge/StudyForge/Features/Quizzes/"
        "ios/StudyForge/StudyForge/Features/Recall/"
        "ios/StudyForge/StudyForge/Features/Groups/Moderation/"
      )
      # F16 (moderated group chat) extends F09's group chat, which M4 owns. To keep the two
      # lanes disjoint the boundary is drawn by FILE, not by directory: M4 keeps every F09
      # group-space and live-quiz file, and M5 takes exactly the two chat files plus its own
      # `Moderation/` and `Recall/` subdirectories.
      #
      # WHY THE TWO CHAT FILES MOVE TO M5
      #   `GroupChatView.swift` and `GroupChatViewModel.swift` existed in the base tree but
      #   appeared in NO member's TOUCH list, so no member could modify them at all (the
      #   guard's NEW rule only accepts files that do not yet exist). F16 is the feature that
      #   has to change them, so they are now owned, by M5.
      TOUCH=(
        "ios/StudyForge/StudyForge/Features/Groups/GroupChatView.swift"
        "ios/StudyForge/StudyForge/Features/Groups/GroupChatViewModel.swift"
        # 1 Dec 2026 — F05 tests. ALL SEVEN are named, not just the three on this base: four of
        # them (QuizSessionViewModelTests, QuizSessionTimingTests, QuizQuestionShaperTests,
        # QuizzesHomeViewModelTests) exist only in #169 ⊂ #170 ⊂ #168. Naming them now means the
        # permission does not silently vanish once those files become existing files at BASE,
        # where NEW stops applying. TOUCH is existence-agnostic, so the four absent names are inert.
        "ios/StudyForge/StudyForgeTests/QuizGenerateViewModelTests.swift"
        "ios/StudyForge/StudyForgeTests/QuizStoreTests.swift"
        "ios/StudyForge/StudyForgeTests/QuizTakeViewModelTests.swift"
        "ios/StudyForge/StudyForgeTests/QuizSessionViewModelTests.swift"
        "ios/StudyForge/StudyForgeTests/QuizSessionTimingTests.swift"
        "ios/StudyForge/StudyForgeTests/QuizQuestionShaperTests.swift"
        "ios/StudyForge/StudyForgeTests/QuizzesHomeViewModelTests.swift"
        # F04 — RETAINED (F04 is M2's now); F12 suite.
        "ios/StudyForge/StudyForgeTests/FlashcardReviewViewModelTests.swift"
        "ios/StudyForge/StudyForgeTests/FlashcardGenerateViewModelTests.swift"
        "ios/StudyForge/StudyForgeTests/AdminTests.swift"
      )
      NEW=(
        "ios/StudyForge/StudyForge/Core/Groups/Moderation/"
        "ios/StudyForge/StudyForge/Core/Recall/"
        "ios/StudyForge/StudyForge/Features/Groups/Moderation/"
        "ios/StudyForge/StudyForge/Features/Recall/"
        "ios/StudyForge/StudyForgeTests/"
      ) ;;
esac

# Array lengths, so an empty TOUCH/NEW never expands under `set -u` on bash 3.2 (macOS).
TOUCH_LEN="${#TOUCH[@]}"
NEW_LEN="${#NEW[@]}"
DIRS_LEN="${#DIRS[@]}"

# 1 Dec 2026 — a member must not be blocked by their OWN carve-out entry.
# CARVE_OUTS is global: `Features/Groups/Moderation/` is carved out of M4's `Features/Groups/`
# because it is M5's — but it is also listed verbatim in M5's DIRS, and the carve test then
# refused M5 her own F16 screens. Pre-existing on develop and on feat/ios-native-polish.
# Fix: drop any carve entry that is also one of THIS member's own DIRS entries. A carve aimed at
# another member (e.g. M4's view of `Moderation/`) is untouched, because it never equals a DIRS
# entry of hers.
EFFECTIVE_CARVE=()
for _c in ${CARVE_OUTS[@]+"${CARVE_OUTS[@]}"}; do
  _own=0
  for _d in ${DIRS[@]+"${DIRS[@]}"}; do [[ "$_c" == "$_d" ]] && { _own=1; break; }; done
  [[ "$_own" -eq 0 ]] && EFFECTIVE_CARVE+=("$_c")
done
CARVE_LEN="${#EFFECTIVE_CARVE[@]}"

# Declared shared files: anyone may touch these, under the protocol below.
SHARED=(
  "ios/StudyForge/StudyForge/App/AppContainer.swift"
  "ios/StudyForge/StudyForge/Resources/en.lproj/Localizable.strings"
)

# Nobody touches these, ever. The owner's list is shorter: docs, deliverables, tools, research,
# backend and the repo-level files ARE the owner's lane (see OWNED_DIRS above), so only the
# project file stays forbidden for the owner. `backend/` was forbidden to EVERYONE until
# 18 Oct 2026, which contradicted docs/10 §4 - where M1 owns the Firebase project and the rules
# in S0 and the security audit plus rules re-test in S5. It stays forbidden for M2–M5.
# PR #173 also grants backend access to M3.
if [[ "$OWNER_MODE" -eq 1 || "$PROJECT_WIDE" -eq 1 ]]; then
  FORBIDDEN_RE='^(ios/StudyForge/StudyForge\.xcodeproj/|ios/StudyForge/StudyForge\.xcworkspace/)'
else
  FORBIDDEN_RE='^(ios/StudyForge/StudyForge\.xcodeproj/|ios/StudyForge/StudyForge\.xcworkspace/|docs/|deliverables/|backend/|tools/|\.github/|README\.md$|\.mailmap$|\.gitignore$)'
fi

BRANCH="$(git rev-parse --abbrev-ref HEAD)"
FAILED=0

hdr "check-lane.sh - $NAME ($MEMBER, $ID)"
hdr "your features: $FEATURES"
[[ "$PROJECT_WIDE" -eq 1 ]] && ylw "PROJECT-WIDE access: every feature, test and doc. Implementation ownership is unchanged."

# ── 1. branch guard ─────────────────────────────────────────────────────
PROTECTED_BYPASS=0
if [[ "$BRANCH" == "main" || "$BRANCH" == "develop" ]]; then
  if [[ "$OWNER_MODE" -eq 1 && "$ALLOW_PROTECTED" -eq 1 ]]; then
    PROTECTED_BYPASS=1
    ylw "OWNER BYPASS: you are on '$BRANCH' and passed --allow-protected."
    printf '     The pull-request rule still applies to M2, M3 and M4. This exemption is\n'
    printf '     yours alone (decision recorded in docs/12 §3.1 and docs/09 D26).\n'
    printf '     For anything that is not an owner hotfix, prefer a branch and a PR.\n'
    printf '     Every commit you make here is permanent on the shared branch: no force-push.\n'
  else
    red "REFUSING: you are on '$BRANCH'. Never work or commit on a protected branch."
    printf '  Create your own branch first:\n'
    if [[ "$OWNER_MODE" -eq 1 ]]; then
      printf '    bash tools/new-branch.sh docs/your-slug\n'
      printf '  Or, for an owner hotfix only: bash tools/check-lane.sh owner --allow-protected\n'
    else
      printf '    bash tools/new-branch.sh feat/Fxx-your-slug\n'
    fi
    exit 1
  fi
fi
if [[ "$BRANCH" == "HEAD" || -z "$BRANCH" ]]; then
  red "REFUSING: detached HEAD. Switch to your own feature branch."
  exit 1
fi
if [[ "$PROTECTED_BYPASS" -eq 1 ]]; then
  ylw "OK  branch is '$BRANCH' - protected, owner bypass active"
else
  grn "OK  branch is '$BRANCH' (not main/develop)"
fi

if [[ "$PROTECTED_BYPASS" -eq 0 && ! "$BRANCH" =~ $BRANCH_RE ]]; then
  ylw "WARN branch '$BRANCH' does not match your expected pattern:"
  printf '     %s\n' "$BRANCH_RE"
  printf '     Allowed feature branches for you: %s\n' "$FEATURES"
fi

# ── 2. collect changed files ────────────────────────────────────────────
BASE="$(git merge-base origin/develop HEAD 2>/dev/null || git merge-base develop HEAD 2>/dev/null || echo "")"
if [[ -z "$BASE" ]]; then
  ylw "WARN no merge-base with develop found; checking the working tree only"
  COMMITTED=""
else
  COMMITTED="$(git diff --name-only "$BASE" HEAD)"
fi
WORKING="$(git diff --name-only HEAD; git diff --name-only --cached; git ls-files --others --exclude-standard)"
CHANGED="$(printf '%s\n%s\n' "$COMMITTED" "$WORKING" | sed '/^$/d' | sort -u)"

if [[ -z "$CHANGED" ]]; then
  grn "OK  no changed files yet"
  printf '\nVERDICT: lane OK\n'
  exit 0
fi

hdr ""
hdr "changed files: $(printf '%s\n' "$CHANGED" | wc -l | tr -d ' ')"

in_list()   { local f="$1"; shift; for e in "$@"; do [[ "$f" == "$e" ]] && return 0; done; return 1; }
under_dir() { local f="$1"; shift; for d in "$@"; do [[ "$f" == "$d"* ]] && return 0; done; return 1; }
exists_base() { [[ -n "$BASE" ]] && git cat-file -e "$BASE:$1" 2>/dev/null; }

SHARED_HIT=0
while IFS= read -r f; do
  [[ -z "$f" ]] && continue
  if [[ "$f" =~ $FORBIDDEN_RE ]]; then
    red "  FORBIDDEN     $f"
    FAILED=1
    continue
  fi
  if [[ "$OWNER_MODE" -eq 1 ]] && under_dir "$f" "${OWNED_DIRS[@]}"; then
    grn "  yours         $f"
    continue
  fi
  if [[ "$f" == research/sprints/* ]]; then
    # The file is `research/sprints/<sprint>/<who>-contribution.md` - the naming the owner used
    # when he created them. This rule required a HYPHEN in front of the name
    # (`*-<who>-contribution.md`), which no member's own log has ever matched, so **every member
    # was refused their own contribution log** - measured 28 Oct 2026 on M3's, and true of M2's,
    # M4's and M5's by the same pattern. The log is the evidence for the 10% Sprints mark, so the
    # guard was blocking the one file it exists to protect. Both spellings are accepted now.
    if [[ "$f" == *"/$WHO-contribution.md" || "$f" == *"-$WHO-contribution.md" ]]; then grn "  yours         $f"
    else red "  NOT YOURS     $f"; FAILED=1; fi
    continue
  fi
  if [[ "$f" == research/cheatsheets/* ]]; then
    if [[ "$f" == *"/$WHO.md" ]]; then grn "  yours         $f"
    else red "  NOT YOURS     $f"; FAILED=1; fi
    continue
  fi
  if [[ "$f" == research/testing/* || "$f" == research/reviews/* ]]; then
    grn "  yours         $f"
    continue
  fi
  if in_list "$f" "${SHARED[@]}"; then
    ylw "  SHARED        $f   (rebase develop first, keep it to 1-2 lines)"
    SHARED_HIT=1
    continue
  fi
  # A directory in your DIRS list is yours, EXCEPT anything another member owns by name - the
  # carve-outs are checked here, so a file given to someone else is never claimed by the
  # directory it happens to sit in.
  if [[ "$OWNER_MODE" -eq 0 && "$DIRS_LEN" -gt 0 ]] && under_dir "$f" "${DIRS[@]}" \
     && { [[ "$CARVE_LEN" -eq 0 ]] || [[ "$PROJECT_WIDE" -eq 1 ]] \
          || ! under_dir "$f" "${EFFECTIVE_CARVE[@]}"; }; then
    grn "  yours         $f"
    continue
  fi
  if [[ "$TOUCH_LEN" -gt 0 ]] && in_list "$f" "${TOUCH[@]}"; then
    grn "  yours         $f"
    continue
  fi
  if [[ "$NEW_LEN" -gt 0 ]] && ! exists_base "$f" && under_dir "$f" "${NEW[@]}"; then
    grn "  new (yours)   $f"
    continue
  fi
  red "  OUT OF LANE   $f"
  FAILED=1
done <<< "$CHANGED"

# ── 3. verdict ──────────────────────────────────────────────────────────
printf '\n'
if [[ $FAILED -eq 1 ]]; then
  red "VERDICT: STOP. You touched something outside your lane."
  printf '  Fix it before committing:\n'
  printf '    git checkout -- <file>        # discard an accidental edit\n'
  printf '    git restore --staged <file>   # unstage it\n'
  printf '  If the change is genuinely needed, ask the team. Do not force it.\n'
  exit 1
fi

if [[ $SHARED_HIT -eq 1 ]]; then
  ylw "VERDICT: lane OK, but you touched a SHARED file. Protocol:"
  printf '  1. git fetch origin && git rebase origin/develop      # before you push\n'
  printf '  2. re-run: bash tools/check-lane.sh %s\n' "$MEMBER"
  printf '  3. keep the shared-file diff to the minimum (1-2 lines)\n'
  printf '  4. if a .strings file changed: python3 tools/check-strings.py\n'
  printf '  5. push. If rejected, rebase again. Never force-push.\n'
  exit 0
fi

grn "VERDICT: lane OK. Safe to commit (one file per commit) and push."

