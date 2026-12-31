//
//  GroupDetailView.swift
//  StudyForge
//
//  I10 — `90_GroupSpace_Detail_Board_{M4}` (docs/03 §I, P0), restyled to the "F09 Group board" mockup:
//  a centred title with the member/online line, the exam countdown card, the shared study plan, the
//  chat action, the pinned resources and the overlapping member stack.
//
//  A PRIVATE REVISION GROUP HAS NO QUIZ
//  -----------------------------------
//  The group board used to offer "Start group quiz", a sheet that ran `LiveQuizView` and gave it
//  `quizzes` to host from. Groups are for revision TOGETHER — a shared planner, a chat, pinned
//  flashcards and summaries — so the entry point has gone. `LiveQuizView`, `LiveQuizViewModel` and
//  `LiveQuizSession` are untouched: the live quiz is still a subject-level screen, and the F16 work
//  builds on it.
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

    /// Used once the group is gone — the owner deleted it, or this member left. There is no board
    /// left to show, so the screen pops back to the list rather than sitting on an empty state.
    @Environment(\.dismiss) private var dismiss

    @State private var viewModel: GroupDetailViewModel
    @State private var isPinning = false
    @State private var isShowingQuizzes = false
    @State private var isShowingInviteCode = false

    /// Whether the pin sheet is still reading its artefact stores.
    @State private var isLoadingPins = false
    @State private var availableDecks: [Deck] = []
    @State private var availableSummaries: [Summary] = []

    /// The exam editor: whether it is open, and the two values being edited.
    @State private var isEditingExam = false
    @State private var examTitleDraft = ""
    @State private var examDateDraft = Date()

    /// The planner's "add a task" alert, and the title being typed into it.
    @State private var isAddingTask = false
    @State private var taskTitleDraft = ""

    /// The two destructive confirmations, and the notice an owner gets instead of leaving.
    @State private var isConfirmingDelete = false
    @State private var isConfirmingLeave = false
    @State private var isShowingOwnerLeaveNotice = false

    /// The owner's edit sheet, and the three values being edited.
    @State private var isEditingGroup = false
    @State private var groupNameDraft = ""
    @State private var iconDraft: String?
    @State private var colorDraft: String?
    @State private var availableMaterials: [Material] = []

    private let store: any GroupStore
    private let materials: any MaterialStore
    private let quizzes: any QuizStore
    private let me: String
    private let currentUserID: String
    private let currentUserRole: AppRole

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

    /// Where the plan limits are read from. Defaulted to the on-device file store — the same file
    /// `AppContainer` wires — so every existing call site keeps compiling unchanged.
    private let subscriptions: any SubscriptionStore

    /// Called when a re-read finds the group deleted, BEFORE this board pops.
    ///
    /// Optional and defaulted, so the preview — and any construction that does not care — keeps
    /// compiling. The list passes it so it can say WHY the student is suddenly back on it.
    private let onGroupDeleted: (() -> Void)?

    init(
        groupId: String,
        store: any GroupStore,
        materials: any MaterialStore,
        quizzes: any QuizStore,
        me: String,
        meUid: String? = nil,
        decks: any DeckStore = InMemoryDeckStore(),
        summaries: any SummaryStore = InMemorySummaryStore(),
        subscriptions: any SubscriptionStore = FileSubscriptionStore(),
        onGroupDeleted: (() -> Void)? = nil,
        currentUserID: String = "",
        currentUserRole: AppRole = .student
    ) {
        let groupQuizzes = GroupQuizStore(personal: quizzes)
        self.store = store
        self.materials = materials
        self.quizzes = groupQuizzes
        self.me = me
        self.meUid = meUid
        self.decks = decks
        self.summaries = summaries
        self.subscriptions = subscriptions
        self.onGroupDeleted = onGroupDeleted
        self.currentUserID = currentUserID
        self.currentUserRole = currentUserRole
        _viewModel = State(initialValue: GroupDetailViewModel(
            groupId: groupId,
            store: store,
            materials: materials,
            decks: decks,
            summaries: summaries,
            quizzes: groupQuizzes,
            subscriptions: subscriptions
        ))
    }

    var body: some View {
        board.modifier(confirmations)
    }

    /// The board itself: the four load states, the surface behind them, the bar's chrome and the ONE
    /// task that loads the group and then watches presence.
    ///
    /// WHY THIS IS NOT `body`
    /// ----------------------
    /// Swift type-checks a view's `body` as a SINGLE expression, and a modifier chain is one expression
    /// however it is written. This board used to carry the switch, the background, the title, the
    /// toolbar, the task, three sheets, an alert and two confirmation dialogs — twelve modifiers — and
    /// the compiler gave up: "unable to type-check this expression in reasonable time". Each named unit
    /// below is small enough to solve on its own, and every value it needs has an explicit type.
    /// Behaviour, copy, layout and accessibility are unchanged.
    private var board: some View {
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
        .background { ColorTokens.surface.ignoresSafeArea() }
        .modifier(GroupBoardBar(title: viewModel.group?.name ?? "", menu: groupMenu))
        // ONE task for both, deliberately: the presence watch has to be cancelled with the screen, so
        // it belongs to the same lifecycle as loading rather than to a second, parallel modifier.
        .task {
            await viewModel.load()
            await viewModel.observePresence()
        }
        .modifier(GroupBoardLifecycle(
            hasLoaded: viewModel.hasLoadedOnce,
            wasDeleted: viewModel.wasDeleted,
            reload: { await viewModel.reload() },
            onDeleted: leaveDeletedGroup
        ))
    }

    /// The group is gone: tell the list why, then pop this board off the stack.
    ///
    /// `dismiss()` pops the BOARD — and because the chat and the quiz are pushed ON this screen, popping
    /// it takes them with it. That is why this lives here rather than in the chat screen, which this lane
    /// may not edit: the board is the screen that owns the stack.
    private func leaveDeletedGroup() {
        onGroupDeleted?()
        dismiss()
    }

    /// The two destructive confirmations and the owner's notice, as ONE value.
    ///
    /// Built here rather than inline so `body` carries a single `.modifier(...)`: the words are computed
    /// once, their types fixed by `GroupConfirmations`' own `let` properties, and the two actions are
    /// plain closures onto the methods below.
    private var confirmations: GroupConfirmations {
        GroupConfirmations(
            isConfirmingDelete: $isConfirmingDelete,
            isConfirmingLeave: $isConfirmingLeave,
            isShowingOwnerLeaveNotice: $isShowingOwnerLeaveNotice,
            deleteTitle: viewModel.deleteConfirmTitle,
            deleteAction: viewModel.deleteActionTitle,
            deleteBody: viewModel.deleteConfirmBody,
            leaveTitle: viewModel.leaveConfirmTitle,
            leaveAction: viewModel.leaveActionTitle,
            leaveBody: viewModel.leaveConfirmBody,
            blockedTitle: viewModel.leaveBlockedTitle,
            blockedBody: viewModel.leaveBlockedBody,
            acknowledge: L10n.commonDone.string,
            onDelete: performDelete,
            onLeave: performLeave
        )
    }

    /// Deletes the group, and pops the board only when the delete actually happened.
    private func performDelete() {
        Task {
            if await viewModel.deleteGroup(uid: meUid, name: me) { dismiss() }
        }
    }

    /// Leaves the group, and pops the board only when the membership was actually removed.
    private func performLeave() {
        Task {
            if await viewModel.leave(uid: meUid, name: me) { dismiss() }
        }
    }

    /// The loaded board, with the four surfaces it can present attached — the pin/share sheet, the exam
    /// editor, the appearance editor and the planner's "add a task" alert.
    ///
    /// The surfaces live HERE rather than in `board`, so no single chain carries them together with the
    /// navigation chrome and the confirmations. Each is still attached to the same view it was: nothing
    /// can present one of them before a group has loaded, so attaching them to the loaded board is
    /// behaviour-preserving rather than a narrowing.
    private func content(_ group: StudyGroup) -> some View {
        boardScroll(group)
            .sheet(isPresented: $isPinning) { pinSheet }
            .sheet(isPresented: $isShowingQuizzes) {
                GroupQuizCatalogView(group: group, me: me, quizStore: quizzes)
            }
            .sheet(isPresented: $isEditingExam) { examSheet }
            .sheet(isPresented: $isEditingGroup) { editSheet }
            .alert(viewModel.plannerHeading, isPresented: $isAddingTask) {
                TextField("", text: $taskTitleDraft)
                Button(L10n.commonCancel.string, role: .cancel) { taskTitleDraft = "" }
                Button(L10n.commonDone.string) { Task { await addTask() } }
            }
    }

    /// The scrolling board itself, with nothing attached to it.
    private func boardScroll(_ group: StudyGroup) -> some View {
        // A `ScrollView` root, deliberately: it fills whatever the navigation container gives it,
        // where a bare `VStack` sizes to its children and can collapse to nothing.
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {
                header

                examCard(group)
                plannerSection(group)
                actionRow(group)
                resourcesSection
                membersSection(group)

                // Lets the last row scroll fully clear of the floating tab bar.
                GroupBottomClearance()
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: Header

    /// The group's mark and its presence line, centred. The navigation bar draws the group's name and
    /// the way back; this is what makes the board recognisably THIS group's — the icon and colour its
    /// owner chose, or the name's own mark and seeded hue when nobody has restyled it.
    private var header: some View {
        VStack(spacing: Spacing.s2) {
            if let group = viewModel.group {
                headerMark(group)
            }

            membersSummary
            streakChip
        }
        .frame(maxWidth: .infinity, alignment: .center)
    }

    /// The group's mark. For the OWNER it is a button onto the edit sheet, badged with a pencil so the
    /// affordance is visible without opening the "..." menu; for everyone else it is the same mark,
    /// unbuttoned. A non-owner therefore sees no control and no badge.
    @ViewBuilder
    private func headerMark(_ group: StudyGroup) -> some View {
        if viewModel.canManage(uid: meUid, name: me) {
            Button { beginEditingGroup() } label: {
                markTile(group)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(viewModel.editTitle)
        } else {
            markTile(group)
                // Decorative for a non-owner: the name is in the bar above, so the mark adds no word.
                .accessibilityHidden(true)
        }
    }

    /// The tinted tile, its icon, and the owner's pencil badge on the corner.
    private func markTile(_ group: StudyGroup) -> some View {
        RoundedRectangle(cornerRadius: Radius.m)
            .fill(GroupAppearance.tint(for: group).opacity(0.18))
            .frame(width: GroupLayout.headerMark, height: GroupLayout.headerMark)
            .overlay(
                Image(systemName: GroupAppearance.icon(for: group))
                    .font(.sfTitleS)
                    .foregroundStyle(GroupAppearance.tint(for: group))
            )
            .overlay(alignment: .bottomTrailing) { pencilBadge }
    }

    /// The badge, drawn ONLY when the mark is a control, so it never suggests an action that is not
    /// there. Decorative: the button itself already carries the "Edit group" label.
    @ViewBuilder
    private var pencilBadge: some View {
        if viewModel.canManage(uid: meUid, name: me) {
            Image(systemName: "pencil")
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.onError)
                .frame(width: Spacing.s5, height: Spacing.s5)
                .background(ColorTokens.primary, in: .circle)
                .accessibilityHidden(true)
        }
    }

    /// The streak chip, directly under the presence line and ALWAYS drawn.
    ///
    /// It used to live inside the study-plan card and only when the streak was above zero, which is how
    /// it went unseen: with no completed tasks the card drew no footer at all, and a student had no way
    /// to learn the feature existed. The number is the DISCUSSION streak — consecutive calendar days
    /// with a message — and zero says what would start one.
    private var streakChip: some View {
        let tint: Color = viewModel.hasStreak ? ColorTokens.accentGold : ColorTokens.textSecondary
        return HStack(spacing: Spacing.s1) {
            Image(systemName: "flame.fill")
                .font(.sfCaption)
                .foregroundStyle(tint)
                .accessibilityHidden(true)

            Text(viewModel.streakTitle)
                .font(.sfFootnote.weight(.semibold))
                .foregroundStyle(tint)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, Spacing.s3)
        .padding(.vertical, Spacing.s1)
        .background(tint.opacity(0.14), in: .capsule)
        .accessibilityLabel(viewModel.streakAccessibilityLabel)
    }

    /// "3 members" · a green dot · "1 online" — the two counts the header carries, both from the
    /// provider-backed `onlineCount` the board already reads.
    private var membersSummary: some View {
        HStack(spacing: Spacing.s1) {
            Text(viewModel.membersTitle())
            Text("·")
            Circle()
                .fill(ColorTokens.success)
                .frame(width: Spacing.s2, height: Spacing.s2)
                .accessibilityHidden(true)
            Text(viewModel.onlineTitle(viewModel.onlineCount))
        }
        .font(.sfFootnote)
        .foregroundStyle(ColorTokens.textSecondary)
        .accessibilityElement(children: .combine)
    }

    // MARK: Actions

    /// Chat is available in every group; competitions are available only in a public subject group.
    private func actionRow(_ group: StudyGroup) -> some View {
        HStack(spacing: Spacing.s3) {
            NavigationLink {
                // Marking read happens when the chat actually APPEARS — the one moment the app knows
                // the messages were looked at. Doing it on the tap would clear the dot for someone who
                // navigated straight back, and doing it on the board's `.task` would clear it before
                // the chat was ever opened.
                GroupChatView(groupId: group.id, store: store, me: me)
                    .onAppear {
                        Task { await viewModel.markChatRead(uid: meUid, name: me) }
                    }
            } label: {
                HStack(spacing: Spacing.s2) {
                    Image(systemName: "bubble.left.and.bubble.right")
                    Text(viewModel.chatTitle)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textPrimary)
                .frame(maxWidth: .infinity, minHeight: GroupLayout.boardAction)
                .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
                // A hairline edge is what reads as "raised" against the cards behind it, in both
                // appearances — the token set has no separate raised surface.
                .overlay(
                    RoundedRectangle(cornerRadius: Radius.m)
                        .stroke(ColorTokens.outline, lineWidth: 1)
                )
                .overlay(alignment: .topTrailing) {
                    if group.hasUnreadChat(uid: meUid, named: me) {
                        Circle()
                            .fill(ColorTokens.error)
                            .frame(width: Spacing.s2, height: Spacing.s2)
                            .padding(Spacing.s2)
                            .accessibilityLabel(viewModel.unreadMessagesLabel)
                    }
                }
            }
            .buttonStyle(.plain)

            if group.isPublicSubject {
                Button { isShowingQuizzes = true } label: {
                    HStack(spacing: Spacing.s2) {
                        Image(systemName: "bolt.fill")
                        Text(L10n.quizTitle.string)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .frame(maxWidth: .infinity, minHeight: GroupLayout.boardAction)
                    .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
                    .overlay(RoundedRectangle(cornerRadius: Radius.m).stroke(ColorTokens.outline, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
    }


    // MARK: Group menu

    /// The board's one menu: what the OWNER may do to the group, and what anyone may do about their
    /// own membership.
    ///
    /// "Delete group" is offered only to the owner, because deleting is the owner's act — a member
    /// leaving is a different thing entirely. "Leave group" is offered to everyone, and the OWNER's
    /// tap explains why it cannot work rather than the control being silently absent: a control that
    /// is missing reads as a bug, and an explanation is one line.
    private var groupMenu: some View {
        Menu {
            if viewModel.canManage(uid: meUid, name: me) {
                Button { beginEditingGroup() } label: {
                    Label(viewModel.editTitle, systemImage: "pencil")
                }

                Button(role: .destructive) { isConfirmingDelete = true } label: {
                    Label(viewModel.deleteTitle, systemImage: "trash")
                }
            }

            Button { isShowingInviteCode = true } label: {
                Label(String(localized: "Invite code"), systemImage: "person.badge.plus")
            }

            Button { leaveTapped() } label: {
                Label(viewModel.leaveTitle, systemImage: "rectangle.portrait.and.arrow.right")
            }
        } label: {
            Image(systemName: "ellipsis.circle")
        }
        .accessibilityLabel(viewModel.optionsTitle)
        .alert(String(localized: "Invite code"), isPresented: $isShowingInviteCode) {
            Button(String(localized: "Copy")) {
                UIPasteboard.general.string = viewModel.group?.inviteCode ?? ""
            }
            Button(String(localized: "Done"), role: .cancel) {}
        } message: {
            Text(verbatim: "Share this code so a classmate can join: \(viewModel.group?.inviteCode ?? "")")
        }
    }

    /// Leaves when this student may, and says why when they may not — the owner's case.
    private func leaveTapped() {
        if viewModel.canLeave(uid: meUid, name: me) {
            isConfirmingLeave = true
        } else {
            isShowingOwnerLeaveNotice = true
        }
    }

    // MARK: Edit sheet (owner)

    /// Opens the edit sheet seeded with what the group looks like NOW, so the controls show the truth
    /// rather than three empty choices.
    private func beginEditingGroup() {
        groupNameDraft = viewModel.group?.name ?? ""
        iconDraft = viewModel.group?.iconName
        colorDraft = viewModel.group?.colorName
        isEditingGroup = true
    }

    private var editSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s6) {
                    SFTextField(
                        label: viewModel.nameFieldLabel,
                        text: $groupNameDraft,
                        placeholder: "",
                        submitLabel: .done,
                        autocorrectionDisabled: false,
                        onSubmit: {}
                    )

                    GroupIconPicker(label: viewModel.iconHeading, selection: $iconDraft)
                    GroupColourPicker(label: viewModel.colourHeading, selection: $colorDraft)

                    // Disabled on an empty name — the same rule the create sheet applies, so the two
                    // sheets cannot disagree about what the app will store.
                    SFPrimaryButton(
                        title: L10n.commonDone.string,
                        isEnabled: StudyGroup.normalisedName(groupNameDraft) != nil,
                        action: { Task { await saveAppearance() } }
                    )
                }
                .padding(Layout.screenMargin)
                .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .background { ColorTokens.surface.ignoresSafeArea() }
            .navigationTitle(viewModel.editTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.commonCancel.string) { isEditingGroup = false }
                }
            }
        }
    }

    private func saveAppearance() async {
        let saved = await viewModel.setAppearance(
            name: groupNameDraft,
            iconName: iconDraft,
            colorName: colorDraft,
            byUid: meUid,
            byName: me
        )
        if saved { isEditingGroup = false }
    }

    // MARK: Resources

    private var resourcesSection: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            HStack(spacing: Spacing.s2) {
                // Sentence case and 13 pt, per the mockup — not the uppercase grouped heading the
                // rest of the board used before.
                Text(viewModel.resourcesHeading)
                    .font(.sfFootnote.weight(.bold))
                    .foregroundStyle(ColorTokens.textPrimary)

                Spacer(minLength: Spacing.s2)

                Button { openPinSheet() } label: {
                    Text(viewModel.pinNewTitle)
                        .font(.sfSubhead)
                        .foregroundStyle(ColorTokens.primary)
                        .frame(minHeight: Layout.minTouchTarget)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(viewModel.pinNewTitle)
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

    /// Opens the share sheet and reads the two stores it offers from.
    private func openPinSheet() {
        isPinning = true
        isLoadingPins = true
        Task {
            // The two reads are sequential rather than concurrent: each one hops to the main actor's
            // store, and a `Task` here is already on it, so this keeps the sheet on one actor.
            availableDecks = await viewModel.availableDecks()
            availableSummaries = await viewModel.availableSummaries()
            isLoadingPins = false
        }
    }

    private func resourceRow(_ resource: GroupResource) -> some View {
        HStack(spacing: Spacing.s3) {
            // A tinted tile in the artefact's own colour, so the kind is recognisable before the
            // title is read.
            RoundedRectangle(cornerRadius: Radius.s)
                .fill(kindTint(resource.kind).opacity(0.18))
                .frame(width: GroupLayout.resourceTile, height: GroupLayout.resourceTile)
                .overlay(
                    Image(systemName: resource.kind.symbolName)
                        .font(.sfBody)
                        .foregroundStyle(kindTint(resource.kind))
                )
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: Spacing.s1) {
                Text(resource.title)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .lineLimit(1)

                // The only subtitle the model carries is who pinned it. A rating is deliberately
                // NOT drawn: `GroupResource` has no rating field, and inventing one would be worse
                // than the honest absence.
                if !resource.pinnedBy.isEmpty {
                    Text(GroupCopy.pinnedBy(resource.pinnedBy))
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: Spacing.s2)

            removeControl(resource)
        }
        .padding(Spacing.s3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
    }

    /// Only the member who shared it, or the group's owner, gets the remove control — the same rule the
    /// view model enforces, so the control and the action cannot disagree. Everyone can still OPEN a
    /// shared item: the artefact itself stays in the sharer's own store.
    @ViewBuilder
    private func removeControl(_ resource: GroupResource) -> some View {
        if viewModel.canRemove(resource, uid: meUid, name: me) {
            Button(role: .destructive) {
                Task { await viewModel.unpin(resource, uid: meUid, name: me) }
            } label: {
                Image(systemName: "pin.slash")
                    .font(.sfBody)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .frame(minWidth: Layout.minTouchTarget, minHeight: Layout.minTouchTarget)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(viewModel.unshareLabel)
        }
    }

    /// A per-kind tint from the subject palette, so the four kinds read apart at a glance.
    private func kindTint(_ kind: GroupResourceKind) -> Color {
        switch kind {
        case .material: ColorTokens.primary
        case .deck:     ColorTokens.secondary
        case .summary:  ColorTokens.Subject.cyan
        case .quiz:     ColorTokens.Subject.amber
        }
    }

    // MARK: Members

    /// The overlapping avatar stack: up to three initials circles, a "+N" when there are more, then
    /// the word "Members". Non-interactive — the board has no separate member-list screen to open.
    private func membersSection(_ group: StudyGroup) -> some View {
        HStack(spacing: Spacing.s3) {
            if !group.members.isEmpty {
                avatarStack(group.members)
            }

            Text(viewModel.membersWord)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)

            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }

    private func avatarStack(_ members: [GroupMember]) -> some View {
        let shown = Array(members.prefix(3))
        let extra = members.count - shown.count

        return HStack(spacing: -GroupLayout.boardAvatarOverlap) {
            ForEach(shown) { member in
                avatar(member)
            }
            if extra > 0 {
                extraAvatar(extra)
            }
        }
    }

    private func avatar(_ member: GroupMember) -> some View {
        // The initials rule is `SFMonogram`'s, so a name reads the same here as it does everywhere
        // else in the app rather than being re-derived.
        Text(SFMonogram.initials(from: member.name))
            .font(.sfCaption.weight(.semibold))
            .foregroundStyle(ColorTokens.onAccent)
            .frame(width: GroupLayout.boardAvatar, height: GroupLayout.boardAvatar)
            .background(ColorTokens.Subject.color(for: member.name), in: .circle)
            // The ring is the screen colour, so overlapping circles stay readable as separate people.
            .overlay(Circle().stroke(ColorTokens.surface, lineWidth: 2))
            .accessibilityHidden(true)
    }

    private func extraAvatar(_ count: Int) -> some View {
        Text(GroupCopy.moreMembers(count))
            .font(.sfCaption.weight(.semibold))
            .foregroundStyle(ColorTokens.textSecondary)
            .frame(width: GroupLayout.boardAvatar, height: GroupLayout.boardAvatar)
            .background(ColorTokens.surfaceVariant, in: .circle)
            .overlay(Circle().stroke(ColorTokens.surface, lineWidth: 2))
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
                        // One flat list, each row carrying its kind's own glyph. Exactly TWO kinds are
                        // offered — the member's own flashcard sets and AI summaries — which is what a
                        // private revision group trades, so the icon tells them apart and the sheet
                        // needs no section headers the catalogue has no copy for.
                        ForEach(availableDecks) { deck in
                            pinRow(symbol: GroupResourceKind.deck.symbolName, title: deck.title) {
                                await viewModel.pin(deck, by: me)
                            }
                        }
                        ForEach(availableSummaries) { summary in
                            pinRow(symbol: GroupResourceKind.summary.symbolName, title: summary.title) {
                                await viewModel.pin(summary, by: me)
                            }
                        }
                    }
                }
                .padding(Layout.screenMargin)
                .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .background { ColorTokens.surface.ignoresSafeArea() }
            .navigationTitle(viewModel.addResourceTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.commonCancel.string) { isPinning = false }
                }
            }
        }
    }

    /// Whether there is nothing to offer, across both kinds the board accepts.
    private var pinCandidatesAreEmpty: Bool {
        availableDecks.isEmpty && availableSummaries.isEmpty
    }

    /// One shareable artefact.
    ///
    /// A shared row rather than two near-identical buttons, so the two kinds cannot drift apart in
    /// layout or accessibility — and so a third kind is one `ForEach`, not another copy of this chrome.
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

    /// The date the group is revising towards, in the mockup's card: a blue-tinted panel with an
    /// EXAM COUNTDOWN overline, the big "N days", the date · title line, and a pencil to edit it.
    ///
    /// Deliberately NOT the same thing as a session: a session is when this group meets, an exam is
    /// what they are all aiming at, and a group can have either without the other. The four cases —
    /// none, today, ahead, passed — are decided by `StudyGroup.examState(from:)`; this only renders
    /// them.
    private func examCard(_ group: StudyGroup) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            HStack(spacing: Spacing.s2) {
                Text(viewModel.examCountdownLabel.uppercased())
                    .font(.sfCaption.weight(.semibold))
                    .tracking(0.6)
                    .foregroundStyle(ColorTokens.primary)

                Spacer(minLength: Spacing.s2)

                if group.hasExam {
                    Button { beginEditingExam(group) } label: {
                        Image(systemName: "pencil")
                            .font(.sfCaption.weight(.semibold))
                            .foregroundStyle(ColorTokens.primary)
                            .frame(width: Layout.minTouchTarget, height: Layout.minTouchTarget)
                            .background(ColorTokens.primary.opacity(0.14), in: .circle)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(viewModel.editExamLabel)
                }
            }

            if group.hasExam {
                Text(viewModel.examCountdownTitle())
                    .font(.sfTitleL)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                if let line = viewModel.examDateLine() {
                    Text(line)
                        .font(.sfSubhead)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } else {
                Text(viewModel.noExamDateTitle)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                Button { beginEditingExam(group) } label: {
                    Text(viewModel.setDateTitle)
                        .font(.sfSubhead.weight(.semibold))
                        .foregroundStyle(ColorTokens.onError)
                        .padding(.horizontal, Spacing.s4)
                        .frame(minHeight: Layout.minTouchTarget)
                        .background(ColorTokens.primary, in: .capsule)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(viewModel.setDateTitle)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        // The tint the mockup asks for: the accent at low opacity fading into the card colour.
        .background {
            LinearGradient(
                colors: [ColorTokens.primary.opacity(0.16), ColorTokens.surfaceVariant],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
        .clipShape(RoundedRectangle(cornerRadius: Radius.l))
        // `.contain`, not `.combine`: the pencil and the Set date button stay reachable controls.
        .accessibilityElement(children: .contain)
    }

    // MARK: Exam sheet

    /// The exam editor — the ONE view every route to it uses.
    ///
    /// Both triggers on the countdown card (`examCard`) call `beginEditingExam(_:)` and then present
    /// this: the pencil when an exam is set, and "Set date" when none is. There is no second sheet and no
    /// second copy — the wording lives in `GroupExamSheet`, read through the view model's own properties.
    private var examSheet: GroupExamSheet {
        GroupExamSheet(
            title: viewModel.examCountdownLabel,
            nameLabel: viewModel.examNameLabel,
            namePlaceholder: viewModel.examNamePlaceholder,
            dateLabel: viewModel.examDateLabel,
            doneTitle: L10n.commonDone.string,
            deleteTitle: L10n.commonDelete.string,
            cancelTitle: L10n.commonCancel.string,
            showsDelete: viewModel.group?.hasExam == true,
            name: $examTitleDraft,
            date: $examDateDraft,
            onSave: { Task { await saveExam() } },
            onDelete: { Task { await clearExam() } },
            onCancel: { isEditingExam = false }
        )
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

    /// The group's shared revision tasks, in the mockup's study-plan card: a bold title with the
    /// "X of Y done" progress and the add action in the header, a 22 pt checkbox per row, and — kept
    /// from the previous layout — the group's revision streak as a compact footer when there is one.
    private func plannerSection(_ group: StudyGroup) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            HStack(spacing: Spacing.s2) {
                Text(viewModel.plannerHeading)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)

                Spacer(minLength: Spacing.s2)

                if viewModel.hasTasks {
                    Text(viewModel.planProgressTitle())
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textSecondary)
                }

                Button {
                    taskTitleDraft = ""
                    isAddingTask = true
                } label: {
                    Image(systemName: "plus")
                        .font(.sfBodyEmph)
                        .foregroundStyle(ColorTokens.primary)
                        .frame(width: Layout.minTouchTarget, height: Layout.minTouchTarget)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(viewModel.addTaskLabel)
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
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
    }

    private func taskRow(_ task: GroupTask) -> some View {
        HStack(alignment: .top, spacing: Spacing.s3) {
            // Completing is open to every member: it is the point of a shared planner. Reopening clears
            // the completion day, so work that was taken back stops counting as done.
            Button {
                Task { await viewModel.toggleTask(task) }
            } label: {
                HStack(alignment: .top, spacing: Spacing.s3) {
                    checkbox(task.isCompleted)

                    VStack(alignment: .leading, spacing: Spacing.s1) {
                        Text(task.title)
                            .font(.sfBody)
                            .foregroundStyle(task.isCompleted ? ColorTokens.textSecondary : ColorTokens.textPrimary)
                            .strikethrough(task.isCompleted, color: ColorTokens.textSecondary)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)

                        if !task.detail.isEmpty {
                            Text(task.detail)
                                .font(.sfCaption)
                                .foregroundStyle(ColorTokens.textSecondary)
                                .lineLimit(3)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        if let due = task.dueAt {
                            Text(due.formatted(date: .abbreviated, time: .omitted))
                                .font(.sfCaption)
                                .foregroundStyle(task.isOverdue() ? ColorTokens.error : ColorTokens.textTertiary)
                        }
                    }

                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .frame(minHeight: Layout.minTouchTarget)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(task.title)
            .accessibilityAddTraits(task.isCompleted ? .isSelected : [])

            // Deletion stays with the author or the owner, exactly as before. A plain control rather
            // than a swipe action, because these rows sit in a `VStack` and `swipeActions` needs a `List`.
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
    }

    // MARK: Revision streak

    // The streak moved to the board HEADER (`streakChip`), where it is always drawn — see the note
    // there. It is no longer a footer on the study-plan card, so there is no second copy of it and no
    // card that shows nothing when the streak is zero.

    /// The 22 pt plan checkbox: a filled accent circle with a white check when done, an empty ring
    /// when not.
    private func checkbox(_ isOn: Bool) -> some View {
        ZStack {
            if isOn {
                Circle().fill(ColorTokens.primary)
                Image(systemName: "checkmark")
                    .font(.sfCaption.weight(.bold))
                    .foregroundStyle(ColorTokens.onError)
            } else {
                Circle().strokeBorder(ColorTokens.textTertiary, lineWidth: 1.5)
            }
        }
        .frame(width: GroupLayout.planCheckbox, height: GroupLayout.planCheckbox)
        .accessibilityHidden(true)
    }

    private func addTask() async {
        await viewModel.addTask(title: taskTitleDraft, byUid: meUid, byName: me)
        taskTitleDraft = ""
    }
}

// MARK: - Chrome

/// The board's navigation-bar chrome: the title, its inline mode and the one menu item.
///
/// Its own unit so the board's own chain stays short — see the note on `board`. Generic over the menu
/// view rather than holding an `AnyView`, so nothing about the menu's type is erased.
private struct GroupBoardBar<Menu: View>: ViewModifier {

    let title: String
    let menu: Menu

    func body(content: Content) -> some View {
        content
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .primaryAction) { menu }
            }
    }
}

/// The board's two destructive confirmations and the owner's notice, in one unit.
///
/// The words arrive already computed, as `let String`s, so nothing here reaches back into the view
/// model and the compiler is not asked to infer anything from a long expression. The actions are plain
/// closures, so a button carries no `await` and no call of its own.
private struct GroupConfirmations: ViewModifier {

    @Binding var isConfirmingDelete: Bool
    @Binding var isConfirmingLeave: Bool
    @Binding var isShowingOwnerLeaveNotice: Bool

    let deleteTitle: String
    let deleteAction: String
    let deleteBody: String
    let leaveTitle: String
    let leaveAction: String
    let leaveBody: String
    let blockedTitle: String
    let blockedBody: String
    let acknowledge: String

    let onDelete: () -> Void
    let onLeave: () -> Void

    func body(content: Content) -> some View {
        content
            // Both are confirmations rather than a single tap: one destroys the group for everyone,
            // the other removes this student's own seat, and neither is recoverable by tapping "back".
            .confirmationDialog(
                deleteTitle,
                isPresented: $isConfirmingDelete,
                titleVisibility: .visible
            ) {
                Button(deleteAction, role: .destructive, action: onDelete)
            } message: {
                Text(deleteBody)
            }
            .confirmationDialog(
                leaveTitle,
                isPresented: $isConfirmingLeave,
                titleVisibility: .visible
            ) {
                Button(leaveAction, role: .destructive, action: onLeave)
            } message: {
                Text(leaveBody)
            }
            .alert(blockedTitle, isPresented: $isShowingOwnerLeaveNotice) {
                Button(acknowledge, role: .cancel) {}
            } message: {
                Text(blockedBody)
            }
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
                        GroupMember(name: "Sara Ali", isOwner: true, isOnline: true),
                        GroupMember(name: "Omar", isOnline: true),
                    ],
                    resources: [
                        GroupResource(kind: .material, referenceId: "m1", title: "Lecture 4 — Normalisation", pinnedBy: "Omar"),
                    ],
                    nextSessionAt: .now.addingTimeInterval(3600)
                ),
            ]),
            materials: InMemoryMaterialStore(seededWith: Material.samples),
            quizzes: InMemoryQuizStore(),
            me: "Sara Ali"
        )
    }
}

/// The board's lifecycle: when to re-read the group, and what to do when a re-read finds it GONE.
///
/// A small modifier rather than three more links on `board`'s chain, for the reason the body-split note
/// above gives: every modifier on one expression is more for the type-checker to solve at once.
private struct GroupBoardLifecycle: ViewModifier {

    /// Whether the first load has already finished, so the first appearance does not read twice.
    let hasLoaded: Bool
    /// Whether a reload found the group missing.
    let wasDeleted: Bool
    /// Re-reads the group without blanking the board.
    let reload: () async -> Void
    /// Leaves the screen — there is no board left to show.
    let onDeleted: () -> Void

    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        content
            // Coming BACK to the board — from the chat, the quiz or a sheet — re-reads it. The board's
            // `.task` runs once, so this is what notices a group the owner deleted while the member was
            // a screen deeper.
            .onAppear {
                guard hasLoaded else { return }
                Task { await reload() }
            }
            // The app coming back to the foreground is the same question asked again. No timer and no
            // polling loop: a read happens when the student looks, and not otherwise.
            .onChange(of: scenePhase) { _, phase in
                guard phase == .active else { return }
                Task { await reload() }
            }
            // The read answered "not there any more": leave, saying why.
            .onChange(of: wasDeleted) { _, deleted in
                guard deleted else { return }
                onDeleted()
            }
    }
}
