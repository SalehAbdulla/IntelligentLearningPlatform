import SwiftUI

/// A local quiz catalog for the existing group competition flow.
/// The current QuizStore is per-device; this screen does not imply public cross-account sharing.
struct GroupQuizCatalogView: View {

    private enum Sheet: Identifiable {
        case upgrade
        case competition(Quiz)

        var id: String {
            switch self {
            case .upgrade: "upgrade"
            case .competition(let quiz): "quiz-\(quiz.id)"
            }
        }
    }

    @Environment(AppContainer.self) private var container: AppContainer?
    @Environment(\.dismiss) private var dismiss

    @State private var quizzes: [Quiz] = []
    @State private var isLoading = false
    @State private var error: AppError?
    @State private var activeSheet: Sheet?
    @State private var usageError: AppError?
    @State private var competitionsStartedThisMonth = 0
    @State private var joinCode = ""
    @State private var joinNotice: String?

    let group: StudyGroup?
    let me: String
    let quizStore: any QuizStore

    private var plan: SubscriptionPlan? { container?.session?.plan }
    private var hasPaidAccess: Bool { plan == .plus || plan == .pro }

    var body: some View {
        NavigationStack {
            Group {
                if plan == .free {
                    lockedState
                } else if plan == nil {
                    planUnavailableState
                } else if isLoading {
                    ProgressView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let error {
                    SFErrorBanner(error: error, onRecover: { Task { await load() } })
                        .padding(Layout.screenMargin)
                } else {
                    catalog
                }
            }
            .background(ColorTokens.surface)
            .navigationTitle(L10n.quizTitle.string)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.commonClose.string) { dismiss() }
                }
            }
            .task(id: hasPaidAccess) {
                if hasPaidAccess { await load() }
            }
            .sheet(item: $activeSheet) { sheet in
                switch sheet {
                case .upgrade:
                    if let container {
                        upgradeSheet(container: container)
                    } else {
                        planUnavailableState
                    }
                case .competition(let quiz):
                    LiveQuizView(
                        group: group,
                        me: me,
                        quizStore: quizStore,
                        initialQuizId: quiz.id,
                        meUid: container?.session?.id
                    )
                }
            }
        }
    }

    /// The paywall, in a navigation stack of its own, with a way out.
    ///
    /// WHY THE STACK IS NOT OPTIONAL: `PaywallView` has no stack of its own — it is written to be
    /// pushed, and its `navigationDestination` for the order summary only fires when a stack above it
    /// exists. Presented bare in a sheet, "Continue with Plus" set a binding and pushed NOTHING, so
    /// checkout could not be reached from here at all. The sheet's content is a new presentation
    /// root, so it needs its own stack; and a modal with no stack has no back button either, which is
    /// why the Close button is added here rather than assumed from a parent.
    private func upgradeSheet(container: AppContainer) -> some View {
        NavigationStack {
            PaywallView(container: container)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(L10n.commonClose.string) { activeSheet = nil }
                    }
                }
        }
    }

    private var lockedState: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s4) {
                VStack(alignment: .leading, spacing: Spacing.s2) {
                    Label("Group quizzes are locked", systemImage: "lock.fill")
                        .font(.sfTitleM)
                        .foregroundStyle(ColorTokens.textPrimary)

                    Text("Free users cannot start group competitions. Plus includes 10 starts per calendar month; Pro is unlimited.")
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                VStack(alignment: .leading, spacing: Spacing.s2) {
                    Text("Still open on Free")
                        .font(.sfSubhead)
                        .foregroundStyle(ColorTokens.textPrimary)

                    Text("Subject group chat · your own quizzes · study plan · progress")
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(Spacing.s4)
                .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))

                SFPrimaryButton(title: "See plans") { activeSheet = .upgrade }
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }

    private var planUnavailableState: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Label("Plan unavailable", systemImage: "lock.fill")
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)
            Text("Sign in to verify access to group quizzes.")
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Layout.screenMargin)
    }

    private var catalog: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s4) {
                Text("Available quizzes · this device")
                    .font(.sfTitleS)
                    .foregroundStyle(ColorTokens.textPrimary)

                Text("Public publishing across accounts is Planned. These quizzes are stored locally.")
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textSecondary)

                joinByCodeSection

                if let joinNotice {
                    Text(joinNotice)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.warningText)
                        .fixedSize(horizontal: false, vertical: true)
                }

                if quizzes.isEmpty {
                    Text(L10n.groupQuizNoQuizzes.string)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textSecondary)
                } else {
                    ForEach(quizzes) { quiz in
                        card(quiz)
                    }
                }

                if let usageError {
                    SFErrorBanner(error: usageError, onRecover: nil)
                }

                if plan == .plus {
                    Text("\(competitionsStartedThisMonth) of 10 this month")
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textSecondary)
                } else if plan == .pro {
                    Text("Unlimited competitions this month")
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textSecondary)
                }
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }

    /// "Join with a code" — resolves a code against THIS device's quizzes.
    ///
    /// The code lives on the quiz (derived from its id when an older quiz has none), so it is stable
    /// across launches. Cross-device lookup is Planned and the catalog says so.
    private var joinByCodeSection: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text("Join with a code")
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textPrimary)

            HStack(spacing: Spacing.s2) {
                TextField("", text: $joinCode)
                    .font(.sfMono)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .padding(Spacing.s3)
                    .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
                    .overlay(
                        RoundedRectangle(cornerRadius: Radius.m)
                            .stroke(ColorTokens.outline, lineWidth: 1)
                    )
                    .onChange(of: joinCode) { _, newValue in
                        let cleaned = newValue.uppercased().filter { $0.isLetter || $0.isNumber }
                        joinCode = String(cleaned.prefix(6))
                    }
                    .accessibilityLabel("Competition code")

                Button {
                    Task { await joinByCode() }
                } label: {
                    Text("Join")
                        .font(.sfBodyEmph)
                        .foregroundStyle(
                            joinCode.count == 6 ? ColorTokens.primary : ColorTokens.textTertiary
                        )
                        .frame(minWidth: Layout.minTouchTarget, minHeight: Layout.minTouchTarget)
                }
                .buttonStyle(.plain)
                .disabled(joinCode.count != 6)
            }

            Text("Codes resolve on this device. Codes work across devices is Planned.")
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func card(_ quiz: Quiz) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.s2) {
                Text(quiz.title)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .multilineTextAlignment(.leading)

                Spacer(minLength: Spacing.s2)

                Image(systemName: "arrow.up.right")
                    .foregroundStyle(ColorTokens.primary)
                    .accessibilityHidden(true)
            }

            if let average = quiz.averageRating {
                Text(String(format: "%.1f ★ average · %@", average, ratingCountText(quiz.ratings.count)))
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textSecondary)
            } else {
                Text("No ratings yet · 0 ratings")
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textSecondary)
            }

            Text("Local join code: \(quiz.joinCode)")
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textSecondary)
                .textSelection(.enabled)

            SFPrimaryButton(title: "Join competition") {
                Task { await startCompetition(quiz) }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s3)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
    }

    private func load() async {
        guard hasPaidAccess else { return }
        isLoading = true
        error = nil
        defer { isLoading = false }

        do {
            quizzes = try await quizStore.all()

            if let session = container?.session {
                competitionsStartedThisMonth = try await GroupQuizUsageStore(userID: session.id)
                    .usage().competitionsStarted
            }
        } catch {
            self.error = AppError.from(error)
        }
    }

    /// Resolves a typed code to a competition and starts it.
    ///
    /// A code that matches nothing is named rather than ignored, and the message says why: the
    /// catalogue only knows this device's quizzes.
    private func joinByCode() async {
        let code = joinCode.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard !code.isEmpty else { return }

        joinNotice = nil
        usageError = nil

        // A code can be typed before `load()` finishes; read once more rather than reporting a
        // false "no quiz" because the list was still empty.
        if quizzes.isEmpty {
            quizzes = (try? await quizStore.all()) ?? quizzes
        }

        guard let quiz = quizzes.first(where: { $0.joinCode == code }) else {
            joinNotice = "No quiz on this device uses the code \(code). Cross-device codes are Planned."
            return
        }

        joinCode = ""
        await startCompetition(quiz)
    }

    private func startCompetition(_ quiz: Quiz) async {
        guard let session = container?.session else {
            usageError = .authInvalidInput(reason: "Sign in to start a group quiz.")
            return
        }

        let usageStore = GroupQuizUsageStore(userID: session.id)
        do {
            let canStart = try await usageStore.recordStart(plan: session.plan)
            if canStart {
                usageError = nil
                competitionsStartedThisMonth = try await usageStore.usage().competitionsStarted
                // Registered BEFORE the sheet opens: a competition that starts is the moment the
                // quiz becomes something the star rule can judge, and the register call is what
                // tells it who published it and how big the audience is.
                await publishToStarRule(quiz, in: session)
                activeSheet = .competition(quiz)
            } else {
                usageError = session.plan == .free
                    ? .authInvalidInput(reason: "Upgrade to Plus or Pro to start group quizzes.")
                    : .authInvalidInput(reason: "You have reached 10 group competitions this month.")
            }
        } catch {
            usageError = AppError.from(error)
        }
    }

    private func ratingCountText(_ count: Int) -> String {
        count == 1 ? "1 rating" : "\(count) ratings"
    }

    /// Tells the star rule's store that this quiz is being competed on.
    ///
    /// Only a quiz with a recorded author can earn stars — there is nobody to award them to
    /// otherwise — so a quiz saved before authorship existed is simply not registered. The audience
    /// is the group's other members, which is what sizes the star quorum.
    ///
    /// The competition date is passed as NOW: starting a competition opens the window, and the star
    /// rule holds the contribution pending for its seven days rather than awarding it the moment the
    /// quorum arrives. That is what makes the window a fact about the competition instead of a number
    /// the rule guessed at.
    ///
    /// A failure here must not stop the competition: the start is already counted against the
    /// allowance, and a store that could not be written is not a reason to strand the student in a
    /// catalogue they have paid for. The stars card reports its own read failures.
    private func publishToStarRule(_ quiz: Quiz, in session: UserSession) async {
        guard let container,
              let authorUID = quiz.ownerUid,
              !authorUID.isEmpty else { return }

        let otherPaidMembers = max(0, (group?.members.count ?? 1) - 1)
        do {
            try await container.rewardRatings.registerPublication(
                itemID: quiz.id,
                authorUID: authorUID,
                title: quiz.title,
                course: group?.subject ?? group?.name ?? "",
                otherPaidMembers: otherPaidMembers,
                publishedAt: .now,
                competitionEndedAt: .now
            )
        } catch {
            // Deliberately silent: the competition is the student's action here, and a star ledger
            // that could not be written is not their problem to solve on this screen.
        }
    }
}