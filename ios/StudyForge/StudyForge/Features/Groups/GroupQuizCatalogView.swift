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
                        PaywallView(container: container)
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

    private var lockedState: some View {
        VStack(alignment: .leading, spacing: Spacing.s4) {
            Label("Group quizzes are locked", systemImage: "lock.fill")
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)

            Text("Plus and Pro plans can use the group quiz flow.")
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)

            Button(L10n.subscriptionUpgrade.string) {
                activeSheet = .upgrade
            }
            .font(.sfBodyEmph)
            .foregroundStyle(ColorTokens.primary)
            .frame(minHeight: Layout.minTouchTarget)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Layout.screenMargin)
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

                if quizzes.isEmpty {
                    Text(L10n.groupQuizNoQuizzes.string)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textSecondary)
                } else {
                    ForEach(quizzes) { quiz in
                        Button {
                            Task { await startCompetition(quiz) }
                        } label: {
                            VStack(alignment: .leading, spacing: Spacing.s2) {
                                HStack {
                                    Text(quiz.title)
                                        .font(.sfBodyEmph)
                                        .foregroundStyle(ColorTokens.textPrimary)
                                        .multilineTextAlignment(.leading)
                                    Spacer(minLength: Spacing.s2)
                                    Image(systemName: "arrow.up.right")
                                        .foregroundStyle(ColorTokens.primary)
                                }
                                Text("Local code: \(quiz.id)")
                                    .font(.sfCaption)
                                    .foregroundStyle(ColorTokens.textSecondary)
                                    .textSelection(.enabled)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(Spacing.s3)
                            .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }

    private func load() async {
        guard hasPaidAccess else { return }
        isLoading = true
        error = nil
        defer { isLoading = false }

        do {
            quizzes = try await quizStore.all()
        } catch {
            self.error = AppError.from(error)
        }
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
}