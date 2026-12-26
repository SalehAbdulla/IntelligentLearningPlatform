//
//  GroupDetailView.swift
//  StudyForge
//
//  I10 — `90_GroupSpace_Detail_Board_{M4}` (docs/03 §I, P0). The shared board: pinned resources, the
//  member list with presence, and the way into the chat (I11) and the live quiz (I12–I14).
//
//  WHERE PRESENCE COMES FROM
//  -------------------------
//  The dots and the online count are read from the view model, which asks an injected
//  `PresenceProvider` — so a live source can replace the stored flag without this screen changing. The
//  watch is started in the board's single `.task`, beside loading, so it is cancelled with the screen.
//

import SwiftUI

// Accessibility: the add-resource button is labelled, the decorative glyphs are hidden, and each member row
// reads as one element.

struct GroupDetailView: View {

    @State private var viewModel: GroupDetailViewModel
    @State private var isPinning = false

    /// Whether the pin sheet is still reading its artefact stores.
    @State private var isLoadingPins = false
    @State private var availableMaterials: [Material] = []
    @State private var availableDecks: [Deck] = []
    @State private var availableSummaries: [Summary] = []
    @State private var availableQuizzes: [Quiz] = []
    @State private var isStartingQuiz = false

    /// The exam editor: whether it is open, and the two values being edited.
    @State private var isEditingExam = false
    @State private var examTitleDraft = ""
    @State private var examDateDraft = Date()

    /// The planner's "add a task" alert, and the title being typed into it.
    @State private var isAddingTask = false
    @State private var taskTitleDraft = ""

    private let store: any GroupStore
    private let materials: any MaterialStore
    private let quizzes: any QuizStore
    private let me: String

    /// The signed-in student's Firebase uid, when the app knows it. Optional and defaulted so the
    /// existing call site keeps compiling, and forwarded to the quiz so host identity can be resolved
    /// by uid rather than by a display name two classmates could share.
    private let meUid: String?

    /// The three other artefact stores the pin sheet reads from.
    ///
    /// Defaulted so `GroupListView`'s call site — and `SignedInHomeView`'s above it — keeps compiling
    /// unchanged. The board reads these; it never writes to them, so M2's data stays M2's. Wiring the
    /// real stores is the M3 handoff line recorded in the F09 report: without it, a group can pin
    /// materials and quizzes (the quiz store already arrives) but sees nothing to pin from decks or
    /// summaries, which is the honest "not available here" state rather than a fabricated list.
    private let decks: any DeckStore
    private let summaries: any SummaryStore

    init(
        groupId: String,
        store: any GroupStore,
        materials: any MaterialStore,
        quizzes: any QuizStore,
        me: String,
        meUid: String? = nil,
        decks: any DeckStore = InMemoryDeckStore(),
        summaries: any SummaryStore = InMemorySummaryStore()
    ) {
        self.store = store
        self.materials = materials
        self.quizzes = quizzes
        self.me = me
        self.meUid = meUid
        self.decks = decks
        self.summaries = summaries
        _viewModel = State(initialValue: GroupDetailViewModel(
            groupId: groupId,
            store: store,
            materials: materials,
            decks: decks,
            summaries: summaries,
            quizzes: quizzes
        ))
    }

    var body: some View {
        Group {
            if viewModel.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let error = viewModel.error {
                SFErrorBanner(error: error, onRecover: { Task { await viewModel.load() } })
                    .padding(Layout.screenMargin)
            } else if let group = viewModel.group {
                content(group)
            } else {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(ColorTokens.surface)
        .navigationTitle(viewModel.group?.name ?? "")
        .navigationBarTitleDisplayMode(.inline)
        // ONE task for both, deliberately: the presence watch has to be cancelled with the screen, so
        // it belongs to the same lifecycle as loading rather than to a second, parallel modifier.
        .task {
            await viewModel.load()
            await viewModel.observePresence()
        }
        .sheet(isPresented: $isPinning) { pinSheet }
        .sheet(isPresented: $isEditingExam) { examSheet }
        .alert(viewModel.plannerHeading, isPresented: $isAddingTask) {
            TextField("", text: $taskTitleDraft)
            Button(L10n.commonCancel.string, role: .cancel) { taskTitleDraft = "" }
            Button(L10n.commonDone.string) { Task { await addTask() } }
        }
        .sheet(isPresented: $isStartingQuiz) {
            LiveQuizView(
                group: viewModel.group,
                me: me,
                meUid: meUid,
                quizStore: quizzes
            )
        }
    }

    private func content(_ group: StudyGroup) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {
                Text("\(viewModel.memberCountTitle(group.members.count)) · \(viewModel.onlineTitle(viewModel.onlineCount))")
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)

                if let session = group.nextSessionAt {
                    nextSessionCard(session)
                }

                examCard(group)

                plannerSection(group)

                // The two primaries I10 names. Chat is a push; the quiz is a sheet, because it runs
                // to its own completion and then hands back.
                HStack(spacing: Spacing.s3) {
                    NavigationLink {
                        // Marking read happens when the chat actually APPEARS — the one moment the app
                        // knows the messages were looked at. Doing it on the tap would clear the dot for
                        // someone who navigated straight back, and doing it on the board's `.task` would
                        // clear it before the chat was ever opened.
                        GroupChatView(groupId: group.id, store: store, me: me)
                            .onAppear {
                                Task { await viewModel.markChatRead(uid: meUid, name: me) }
                            }
                    } label: {
                        HStack(spacing: Spacing.s2) {
                            Label(viewModel.chatTitle, systemImage: "bubble.left.and.bubble.right")
                            if group.hasUnreadChat(uid: meUid, named: me) {
                                Circle()
                                    .fill(ColorTokens.error)
                                    .frame(width: Spacing.s2, height: Spacing.s2)
                                    .accessibilityHidden(true)
                            }
                        }
                        .font(.sfBodyEmph)
                        .foregroundStyle(ColorTokens.primary)
                        .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget)
                        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
                    }
                    .buttonStyle(.plain)

                    Button {
                        isStartingQuiz = true
                    } label: {
                        Label(viewModel.startQuizTitle, systemImage: "bolt.fill")
                            .font(.sfBodyEmph)
                            .foregroundStyle(ColorTokens.primary)
                            .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget)
                    }
                    .buttonStyle(.plain)
                }

                resourcesSection
                membersSection(group)
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }

    private func nextSessionCard(_ date: Date) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s1) {
            Text(L10n.groupNextSession.string)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)
            Text(date.formatted(date: .abbreviated, time: .shortened))
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(ColorTokens.primaryContainer, in: .rect(cornerRadius: Radius.l))
    }

    // MARK: Resources

    private var resourcesSection: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            HStack {
                Text(viewModel.boardHeading)
                    .font(.sfTitleS)
                    .foregroundStyle(ColorTokens.textPrimary)
                Spacer(minLength: Spacing.s2)
                Button {
                    isPinning = true
                    isLoadingPins = true
                    Task {
                        // The four reads are sequential rather than concurrent: each one hops to the
                        // main actor's store, and a `Task` here is already on it, so this keeps the
                        // whole sheet on one actor instead of fanning out to four.
                        availableMaterials = await viewModel.availableMaterials()
                        availableDecks = await viewModel.availableDecks()
                        availableSummaries = await viewModel.availableSummaries()
                        availableQuizzes = await viewModel.availableQuizzes()
                        isLoadingPins = false
                    }
                } label: {
                    Image(systemName: "plus")
                        .font(.sfBody)
                        .foregroundStyle(ColorTokens.primary)
                        .frame(minWidth: Layout.minTouchTarget, minHeight: Layout.minTouchTarget)
                }
                .accessibilityLabel(viewModel.addResourceTitle)
            }

            if viewModel.resources.isEmpty {
                Text(viewModel.noResourcesTitle)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
            } else {
                ForEach(viewModel.resources) { resource in
                    resourceRow(resource)
                }
            }
        }
    }

    private func resourceRow(_ resource: GroupResource) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            HStack(spacing: Spacing.s3) {
                Image(systemName: resource.kind.symbolName)
                    .font(.sfBody)
                    .foregroundStyle(ColorTokens.primary)
                    .frame(minWidth: Spacing.s6, alignment: .leading)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: Spacing.s1) {
                    Text(resource.title)
                        .font(.sfBodyEmph)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .lineLimit(2)
                    Text(resource.pinnedBy)
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textSecondary)
                }

                Spacer(minLength: Spacing.s2)

                Button(role: .destructive) {
                    Task { await viewModel.unpin(resource) }
                } label: {
                    Image(systemName: "pin.slash")
                        .font(.sfBody)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .frame(minWidth: Layout.minTouchTarget, minHeight: Layout.minTouchTarget)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L10n.commonDelete.string)
            }

            ratingSection(resource)
        }
        .padding(Spacing.s3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
    }

    /// The stars and the count under a pinned item, or nothing for an item nobody shared with a uid.
    ///
    /// The buttons are drawn only where the person may actually vote — not on their own pin, not on an
    /// item with no recorded sharer — but the line below stays visible either way, so a sharer can watch
    /// their item reach the quorum. Hiding only the buttons (never the count) is the point: a rating the
    /// viewer cannot give is still a rating they are allowed to see the progress of.
    @ViewBuilder
    private func ratingSection(_ resource: GroupResource) -> some View {
        if resource.sharedByUID != nil {
            VStack(alignment: .leading, spacing: Spacing.s1) {
                if viewModel.canRate(resource, uid: meUid) {
                    starButtons(resource)
                }
                Text(viewModel.ratingSummaryTitle(resource))
                    .font(.sfCaption)
                    .foregroundStyle(
                        viewModel.isRatingHidden(resource)
                            ? ColorTokens.textTertiary
                            : ColorTokens.textSecondary
                    )
            }
        }
    }

    /// Five stars, filled up to the person's own rating. Each is a 44 pt target with its own label.
    private func starButtons(_ resource: GroupResource) -> some View {
        let mine = viewModel.myRating(resource, uid: meUid) ?? 0
        return HStack(spacing: Spacing.s1) {
            ForEach(RatingRules.starRange, id: \.self) { star in
                Button {
                    Task { await viewModel.rate(resource, stars: star, uid: meUid) }
                } label: {
                    Image(systemName: star <= mine ? "star.fill" : "star")
                        .font(.sfBody)
                        .foregroundStyle(star <= mine ? ColorTokens.accentGold : ColorTokens.textTertiary)
                        .frame(width: Layout.minTouchTarget, height: Layout.minTouchTarget)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(viewModel.ratingStarLabel(star))
            }
        }
    }

    // MARK: Members

    private func membersSection(_ group: StudyGroup) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Text(viewModel.membersHeading)
                .font(.sfTitleS)
                .foregroundStyle(ColorTokens.textPrimary)

            ForEach(group.members) { member in
                memberRow(member)
            }
        }
    }

    private func memberRow(_ member: GroupMember) -> some View {
        HStack(spacing: Spacing.s3) {
            // A presence dot. The view model answers — not the flag the group happened to load with —
            // so the provider is the single source, and the dot is the only thing the row needs beyond
            // the name.
            Circle()
                .fill(viewModel.isOnline(member) ? ColorTokens.success : ColorTokens.textTertiary)
                .frame(width: Spacing.s2, height: Spacing.s2)
                .accessibilityHidden(true)

            Image(systemName: "person.circle.fill")
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.primary)
                .accessibilityHidden(true)

            Text(member.name)
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textPrimary)

            Spacer(minLength: Spacing.s2)
        }
        .padding(Spacing.s3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
        .accessibilityElement(children: .combine)
    }

    // MARK: Pin sheet

    private var pinSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s3) {
                    if isLoadingPins {
                        ProgressView()
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .padding(.top, Spacing.s6)
                    } else if pinCandidatesAreEmpty {
                        Text(viewModel.noResourcesTitle)
                            .font(.sfCallout)
                            .foregroundStyle(ColorTokens.textSecondary)
                    } else {
                        // One flat list, each row carrying its kind's own glyph: materials, decks,
                        // summaries and quizzes are all pinnable, and the icon is what tells them apart
                        // without four section headers the catalogue has no copy for.
                        ForEach(availableMaterials) { material in
                            pinRow(symbol: material.source.symbolName, title: material.title) {
                                await viewModel.pin(material, by: me, uid: meUid)
                            }
                        }
                        ForEach(availableDecks) { deck in
                            pinRow(symbol: GroupResourceKind.deck.symbolName, title: deck.title) {
                                await viewModel.pin(deck, by: me, uid: meUid)
                            }
                        }
                        ForEach(availableSummaries) { summary in
                            pinRow(symbol: GroupResourceKind.summary.symbolName, title: summary.title) {
                                await viewModel.pin(summary, by: me, uid: meUid)
                            }
                        }
                        ForEach(availableQuizzes) { quiz in
                            pinRow(symbol: GroupResourceKind.quiz.symbolName, title: quiz.title) {
                                await viewModel.pin(quiz, by: me, uid: meUid)
                            }
                        }
                    }
                }
                .padding(Layout.screenMargin)
                .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .background(ColorTokens.surface)
            .navigationTitle(viewModel.addResourceTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.commonCancel.string) { isPinning = false }
                }
            }
        }
    }

    /// Whether there is nothing to offer, across every kind the board accepts.
    private var pinCandidatesAreEmpty: Bool {
        availableMaterials.isEmpty
            && availableDecks.isEmpty
            && availableSummaries.isEmpty
            && availableQuizzes.isEmpty
    }

    /// One pinnable artefact.
    ///
    /// A shared row rather than four near-identical buttons, so the four kinds cannot drift apart in
    /// layout or accessibility — and so a fifth kind is one `ForEach`, not a third copy of this chrome.
    private func pinRow(
        symbol: String,
        title: String,
        pin: @escaping () async -> Void
    ) -> some View {
        Button {
            Task {
                await pin()
                isPinning = false
            }
        } label: {
            HStack(spacing: Spacing.s3) {
                Image(systemName: symbol)
                    .font(.sfBody)
                    .foregroundStyle(ColorTokens.primary)
                    .accessibilityHidden(true)
                Text(title)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .lineLimit(2)
                Spacer(minLength: 0)
            }
            .padding(Spacing.s3)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
        }
        .buttonStyle(.plain)
    }

    // MARK: Exam countdown

    /// The date the group is revising towards.
    ///
    /// Deliberately NOT the next-session card above it: a session is when this group meets, an exam is
    /// what they are all aiming at, and a group can have either without the other. The countdown comes
    /// from `StudyGroup.examState(from:)`, so the four cases — none, today, ahead, passed — are decided
    /// in one place and the card only renders them.
    private func examCard(_ group: StudyGroup) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            HStack(spacing: Spacing.s2) {
                Text(viewModel.examHeading)
                    .font(.sfSubhead)
                    .foregroundStyle(ColorTokens.textSecondary)

                Spacer(minLength: Spacing.s2)

                Button {
                    beginEditingExam(group)
                } label: {
                    Image(systemName: group.hasExam ? "pencil" : "plus")
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.primary)
                        .frame(minWidth: Layout.minTouchTarget, minHeight: Layout.minTouchTarget)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(viewModel.examHeading)
            }

            if let at = group.examAt {
                if let title = viewModel.examTitle {
                    Text(title)
                        .font(.sfBodyEmph)
                        .foregroundStyle(ColorTokens.textPrimary)
                }

                Text(at.formatted(date: .abbreviated, time: .omitted))
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)

                // A passed exam keeps its line and reads "…ago" rather than vanishing, because "the
                // exam has been and gone" is itself worth knowing.
                if let relative = viewModel.examRelativeText() {
                    Text(relative)
                        .font(.sfFootnote)
                        .foregroundStyle(
                            viewModel.examState.isAhead ? ColorTokens.warningText : ColorTokens.textTertiary
                        )
                }
            } else {
                Text(viewModel.noExamTitle)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
        .accessibilityElement(children: .combine)
    }

    // MARK: Exam sheet

    private var examSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s6) {
                    SFTextField(
                        label: viewModel.examHeading,
                        text: $examTitleDraft,
                        placeholder: "",
                        submitLabel: .done,
                        autocorrectionDisabled: false,
                        onSubmit: {}
                    )

                    DatePicker(
                        viewModel.examDateLabel,
                        selection: $examDateDraft,
                        displayedComponents: .date
                    )
                    .font(.sfBody)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .tint(ColorTokens.primary)

                    SFPrimaryButton(title: L10n.commonDone.string) {
                        Task { await saveExam() }
                    }

                    // Only offered when there IS an exam: a "delete" for something that does not exist
                    // is a control that cannot do anything.
                    if viewModel.group?.hasExam == true {
                        Button(role: .destructive) {
                            Task { await clearExam() }
                        } label: {
                            Text(L10n.commonDelete.string)
                                .font(.sfBodyEmph)
                                .foregroundStyle(ColorTokens.error)
                                .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(Layout.screenMargin)
                .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .background(ColorTokens.surface)
            .navigationTitle(viewModel.examHeading)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.commonCancel.string) { isEditingExam = false }
                }
            }
        }
    }

    private func beginEditingExam(_ group: StudyGroup) {
        examTitleDraft = group.examTitle ?? ""
        examDateDraft = group.examAt ?? .now
        isEditingExam = true
    }

    private func saveExam() async {
        await viewModel.setExam(title: examTitleDraft, at: examDateDraft)
        guard viewModel.error == nil else { return }
        isEditingExam = false
    }

    private func clearExam() async {
        await viewModel.clearExam()
        isEditingExam = false
    }

    // MARK: Shared planner

    /// The group's shared revision tasks, open first, with the revision streak beneath them.
    private func plannerSection(_ group: StudyGroup) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            HStack {
                Text(viewModel.plannerHeading)
                    .font(.sfTitleS)
                    .foregroundStyle(ColorTokens.textPrimary)
                Spacer(minLength: Spacing.s2)
                Button {
                    taskTitleDraft = ""
                    isAddingTask = true
                } label: {
                    Image(systemName: "plus")
                        .font(.sfBody)
                        .foregroundStyle(ColorTokens.primary)
                        .frame(minWidth: Layout.minTouchTarget, minHeight: Layout.minTouchTarget)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(viewModel.plannerHeading)
            }

            if viewModel.hasTasks {
                ForEach(viewModel.tasks) { task in
                    taskRow(task)
                }
            } else {
                Text(L10n.folderNoItems.string)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
            }

            streakCard
        }
    }

    private func taskRow(_ task: GroupTask) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.s3) {
            // Completing is open to every member: it is the point of a shared planner. Reopening clears the
            // completion day, so the streak below cannot rest on work that was taken back.
            Button {
                Task { await viewModel.toggleTask(task) }
            } label: {
                Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.sfBody)
                    .foregroundStyle(task.isCompleted ? ColorTokens.successText : ColorTokens.textTertiary)
                    .frame(minWidth: Layout.minTouchTarget, minHeight: Layout.minTouchTarget)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L10n.commonDone.string)
            .accessibilityAddTraits(task.isCompleted ? .isSelected : [])

            VStack(alignment: .leading, spacing: Spacing.s1) {
                Text(task.title)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .strikethrough(task.isCompleted)
                    .lineLimit(2)

                if !task.detail.isEmpty {
                    Text(task.detail)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .lineLimit(3)
                }

                if let due = task.dueAt {
                    Text(due.formatted(date: .abbreviated, time: .omitted))
                        .font(.sfCaption)
                        .foregroundStyle(task.isOverdue() ? ColorTokens.error : ColorTokens.textTertiary)
                }
            }

            Spacer(minLength: Spacing.s2)

            if viewModel.canDelete(task, uid: meUid, name: me) {
                Button(role: .destructive) {
                    Task { await viewModel.removeTask(task, uid: meUid, name: me) }
                } label: {
                    Image(systemName: "trash")
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .frame(minWidth: Layout.minTouchTarget, minHeight: Layout.minTouchTarget)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L10n.commonDelete.string)
            }
        }
        .padding(Spacing.s3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
    }

    /// The group's revision streak — consecutive days with a completed shared task.
    ///
    /// Shown only when there IS a streak: "Day streak 0" reads as a telling-off, and the catalogue has no copy
    /// for "nothing yet" (M1's lane).
    @ViewBuilder
    private var streakCard: some View {
        let days = viewModel.revisionStreakDays()

        if days > 0 {
            HStack(spacing: Spacing.s3) {
                Image(systemName: "flame.fill")
                    .font(.sfTitleM)
                    .foregroundStyle(ColorTokens.accentGold)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: Spacing.s1) {
                    Text(viewModel.streakLabel)
                        .font(.sfSubhead)
                        .foregroundStyle(ColorTokens.textSecondary)
                    Text(viewModel.streakValueTitle(days))
                        .font(.sfTitleM)
                        .foregroundStyle(ColorTokens.textPrimary)
                }

                Spacer(minLength: Spacing.s2)
            }
            .padding(Spacing.s4)
            .background(ColorTokens.primaryContainer, in: .rect(cornerRadius: Radius.l))
            .accessibilityElement(children: .combine)
        }
    }

    private func addTask() async {
        await viewModel.addTask(title: taskTitleDraft, byUid: meUid, byName: me)
        taskTitleDraft = ""
    }
}

// MARK: - Previews

#Preview("I10 Group board") {
    NavigationStack {
        GroupDetailView(
            groupId: "g1",
            store: InMemoryGroupStore(seededWith: [
                StudyGroup(
                    id: "g1",
                    name: "Database revision",
                    members: [
                        GroupMember(name: "Sara Ali", isOwner: true, isOnline: true, uid: "uid_sara"),
                        GroupMember(name: "Omar", isOnline: true, uid: "uid_omar"),
                    ],
                    resources: [
                        GroupResource(
                            kind: .material,
                            referenceId: "m1",
                            title: "Lecture 4 — Normalisation",
                            pinnedBy: "Omar",
                            sharedByUID: "uid_omar"
                        ),
                    ],
                    nextSessionAt: .now.addingTimeInterval(3600)
                ),
            ]),
            materials: InMemoryMaterialStore(seededWith: Material.samples),
            quizzes: InMemoryQuizStore(),
            me: "Sara Ali",
            meUid: "uid_sara"
        )
    }
}