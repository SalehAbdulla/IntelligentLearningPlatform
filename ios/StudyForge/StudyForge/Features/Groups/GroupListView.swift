
//
//  GroupListView.swift
//  StudyForge
//
//  I08 + I09, `88_GroupSpace_List_{M4}` and `89_GroupSpace_JoinByCode_{M4}` (docs/03 §I, P0). The
//  student's group revision spaces, with a create sheet and a join-by-code sheet.
//
//  WHERE PRESENCE COMES FROM
//  -------------------------
//  The provider is injected here and owned by the view model, which is where each row's count is read
//  (`GroupListViewModel.onlineCount(_:)`). This screen WATCHES nothing: a list of groups has no single
//  stream to follow, so the counts are refreshed by `load()` instead — the same reason the live watch
//  lives on the board, where one group is on screen.
//

import SwiftUI

// MARK: - Layout

/// Feature-local layout constants for the group screens.
///
/// THE BOTTOM CLEARANCE CONSTANT
/// The custom tab bar (`SFTabBar`, mounted with `.safeAreaInset(edge: .bottom)` in `SignedInShellView`)
/// floats over pushed content and covers the last rows of a scroll view. There is NO shared
/// tab-bar-height / bottom-inset constant anywhere in the repository, so this is a FEATURE-LOCAL
/// stand-in; it should become a `Layout` token so no screen carries its own number.
enum GroupLayout {

    /// Trailing clearance so the last row of a group scroll view clears the floating tab bar.
    static let tabBarClearance: CGFloat = 88

    /// The tinted initial tile at the leading edge of a group row.
    static let rowTile: CGFloat = 44

    // MARK: Board (I10 restyle)

    /// The overlapping member-stack circle on the board.
    static let boardAvatar: CGFloat = 32

    /// How far each member circle overlaps the one before it.
    static let boardAvatarOverlap: CGFloat = 10

    /// The study-plan row's checkbox diameter.
    static let planCheckbox: CGFloat = 22

    /// The pinned-resource type tile.
    static let resourceTile: CGFloat = 40

    /// The group's mark at the top of its board.
    static let headerMark: CGFloat = 44

    /// The Chat / Start-group-quiz action height.
    static let boardAction: CGFloat = 48
}

/// The trailing spacer that clears the floating tab bar. Placed as the last element inside a scroll
/// view's content, so the last real row can scroll fully above the bar.
struct GroupBottomClearance: View {

    var body: some View {
        Color.clear
            .frame(height: GroupLayout.tabBarClearance)
            .accessibilityHidden(true)
    }
}

/// An UPPERCASE grouped-section heading — "BOARD", "MEMBERS". Deliberately NOT full width, so it sits
/// inside an `HStack` beside a trailing action without pushing it off the edge.
struct GroupSectionLabel: View {

    let text: String

    var body: some View {
        Text(text.uppercased())
            .font(.sfFootnote.weight(.semibold))
            .tracking(0.4)
            .foregroundStyle(ColorTokens.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
    }
}

/// The list's lifecycle: re-read on returning to the screen, and on coming back to the foreground.
///
/// The SAME rule as the board's lifecycle — no timer and no polling loop; a read happens when the
/// student looks, and not otherwise. It is what drops a group that was deleted from its board, and what
/// makes "Private groups used: N of M" right again after a delete or a leave.
private struct GroupListLifecycle: ViewModifier {

    /// Whether the first load has already finished, so the first appearance does not read twice.
    let hasLoaded: Bool
    /// Re-reads the list without blanking it.
    let reload: () async -> Void

    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        content
            // Coming BACK to the list — from a board, or by switching to this tab — re-reads it.
            .onAppear {
                guard hasLoaded else { return }
                Task { await reload() }
            }
            .onChange(of: scenePhase) { _, phase in
                guard phase == .active else { return }
                Task { await reload() }
            }
    }
}

/// The notice a member sees when their board popped because the owner deleted the group.
///
/// A modifier rather than a third `.sheet`-style link on the screen's chain, and applied to the
/// OUTERMOST view so it presents in all four states — including the empty one, which is what a student
/// owns after their only group is deleted.
private struct GroupDeletedNotice: ViewModifier {

    let title: String
    let message: String
    let acknowledge: String
    @Binding var isPresented: Bool

    func body(content: Content) -> some View {
        content
            .alert(title, isPresented: $isPresented) {
                Button(acknowledge, role: .cancel) {}
            } message: {
                Text(message)
            }
    }
}

// Accessibility: the create button is labelled, and the join-code field announces its label and value.

struct GroupListView: View {

    @State private var viewModel: GroupListViewModel

    /// Set when a member's board was popped because the group was deleted underneath them. The list is
    /// where they land, so the list is what explains it.
    @State private var isShowingGroupDeletedNotice = false
    @State private var isCreating = false
    @State private var isJoining = false

    /// The look the create sheet is choosing. `nil` is "the group's own default mark, and the hue its
    /// name seeds", so an untouched sheet creates exactly what it used to.
    @State private var newIconName: String?
    @State private var newColorName: String?
    @FocusState private var isCodeFocused: Bool

    private let store: any GroupStore
    private let materials: any MaterialStore
    private let quizzes: any QuizStore
    private let me: String
    private let currentUserID: String
    private let currentUserRole: AppRole
    private let assignmentCaller: any GroupModeratorAssignmentCaller

    /// The signed-in student's Firebase uid, when the app knows it.
    ///
    /// Defaulted on purpose, and load-bearing: `GroupListView` is constructed by `SignedInHomeView`,
    /// which this lane does not own, so the parameter has to be additive. A screen that has a real
    /// session passes the uid and gets uid-based identity; one that does not falls back to the
    /// legacy name match. See the M3 handoff note in the F09 report.
    private let meUid: String?

    /// The artefact stores the board pins from. Defaulted for the same reason as `meUid`, and read
    /// only — the board records a reference and never writes to another feature's store.
    private let decks: any DeckStore
    private let summaries: any SummaryStore

    /// Where the plan limits are read from. Defaulted to the on-device file store, which is the same
    /// file `AppContainer` wires, so `SignedInHomeView`'s call site keeps compiling unchanged.
    private let subscriptions: any SubscriptionStore

    /// The provider is optional and defaulted so every existing call site — `SignedInHomeView`'s
    /// included — keeps compiling unchanged: without one, the view model builds
    /// `StoredPresenceProvider(store:)` from the store it is already given.
    init(
        store: any GroupStore,
        materials: any MaterialStore,
        quizzes: any QuizStore,
        me: String,
        meUid: String? = nil,
        decks: any DeckStore = InMemoryDeckStore(),
        summaries: any SummaryStore = InMemorySummaryStore(),
        presence: (any PresenceProvider)? = nil,
        subscriptions: any SubscriptionStore = FileSubscriptionStore(),
        currentUserID: String = "",
        currentUserRole: AppRole = .student,
        assignmentCaller: (any GroupModeratorAssignmentCaller)? = nil
    ) {
        let caller = assignmentCaller ?? FirebaseGroupModeratorAssignmentCaller()
        // `SignedInHomeView` passes `currentUserID` but not `meUid`, so the account id is taken from
        // there. Without it a new group would be saved with no account id on its members.
        let resolvedUid = meUid ?? (currentUserID.isEmpty ? nil : currentUserID)
        self.store = store
        self.materials = materials
        self.quizzes = quizzes
        self.me = me
        self.meUid = resolvedUid
        self.decks = decks
        self.summaries = summaries
        self.subscriptions = subscriptions
        self.currentUserID = currentUserID
        self.currentUserRole = currentUserRole
        self.assignmentCaller = caller
        _viewModel = State(initialValue: GroupListViewModel(
            store: store,
            meUid: resolvedUid,
            me: me,
            presence: presence,
            subscriptions: subscriptions,
            ownerUid: currentUserID.isEmpty ? nil : currentUserID,
            assignmentCaller: caller
        ))
    }
    var body: some View {
        screen
            .modifier(deletedNotice)
            .modifier(GroupListLifecycle(
                hasLoaded: viewModel.hasLoadedOnce,
                reload: { await viewModel.reload() }
            ))
    }

    /// The screen itself — the four states and the chrome — named rather than inlined.
    ///
    /// `body` is two links so the notice below hangs off the OUTERMOST view: attached to the list
    /// instead, it would never appear in the empty state, which is exactly the state a deleted group can
    /// leave behind.
    private var screen: some View {
        Group {
            if viewModel.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let error = viewModel.error {
                SFErrorBanner(error: error, onRecover: { Task { await viewModel.load() } })
                    .padding(Layout.screenMargin)
            } else if viewModel.isEmpty || visibleGroups.isEmpty {
                emptyState
            } else {
                groupList
            }
        }
        // ONE navy surface for the WHOLE screen, edge to edge. `ignoresSafeArea` is the load-bearing
        // part: a plain `.background(_:)` fills the view's FRAME, and a frame stops at the safe-area
        // insets — so the status-bar strip, the home-indicator strip and the area behind the floating
        // tab bar were left to the window, which paints BLACK in dark mode. Those strips are the black.
        .background { ColorTokens.surface.ignoresSafeArea() }
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(viewModel.joinButtonTitle) { isJoining = true }
            }
            ToolbarItem(placement: .primaryAction) {
                Button { beginCreating() } label: { Image(systemName: "plus") }
                    .accessibilityLabel(viewModel.newGroupTitle)
            }
        }
        .sheet(isPresented: $isCreating) { createSheet }
        .sheet(isPresented: $isJoining) { joinSheet }
        .task { await viewModel.load() }
    }

    /// "This group was deleted by its owner" — what a member is told when their board popped.
    private var deletedNotice: GroupDeletedNotice {
        GroupDeletedNotice(
            title: viewModel.groupDeletedTitle,
            message: viewModel.groupDeletedMessage,
            acknowledge: L10n.commonDone.string,
            isPresented: $isShowingGroupDeletedNotice
        )
    }

    /// A group is shown only to accounts that belong to it, so a second account on the same device
    /// does not see, or write in, a classmate's group. Public subject spaces and older groups that
    /// carry no account ids stay visible.
    private var visibleGroups: [StudyGroup] {
        viewModel.groups.filter { group in
            guard let meUid else { return true }
            let uids = group.members.compactMap(\.uid)
            return group.isPublicSubject || uids.isEmpty || uids.contains(meUid)
        }
    }

    private var groupList: some View {
        List {
            // The plan's own accounting, on the screen where groups are made. A first ROW rather than a
            // bar above the `List`, deliberately: a bare container around a `List` is the shape that
            // left the F09 board with nothing to draw.
            Text(viewModel.usageTitle)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textSecondary)
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(
                    top: Spacing.s1,
                    leading: Layout.screenMargin,
                    bottom: Spacing.s1,
                    trailing: Layout.screenMargin
                ))

            ForEach(visibleGroups) { group in
                NavigationLink {
                    GroupDetailView(
                        groupId: group.id,
                        store: store,
                        materials: materials,
                        quizzes: quizzes,
                        me: me,
                        meUid: meUid,
                        decks: decks,
                        summaries: summaries,
                        subscriptions: subscriptions,
                        // The board is pushed FROM this list, so the list is where the student lands when
                        // the group disappears — and the list is what can explain why.
                        onGroupDeleted: { isShowingGroupDeletedNotice = true },
                        currentUserID: currentUserID,
                        currentUserRole: currentUserRole
                    )
                } label: {
                    row(group)
                }
                // The row paints nothing of its own, so the List can never draw a different colour
                // behind one row than behind the screen.
                .listRowBackground(Color.clear)
            }

            // Lets the last group scroll fully clear of the floating tab bar.
            GroupBottomClearance()
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        // Stated on the list as well as on the screen, so the platform's own list background can never
        // show through a transparent scroll view.
        .background(ColorTokens.surface)
    }

    private func row(_ group: StudyGroup) -> some View {
        HStack(spacing: Spacing.s4) {
            // The group's tile: the colour its owner chose, or the hue its own name seeds — so a group
            // nobody has restyled looks exactly as it did before an owner could restyle it.
            // A tinted tile in the group's own colour, so a group is recognisable at a glance and the
            // row matches its board.
            RoundedRectangle(cornerRadius: Radius.m)
                .fill(GroupAppearance.tint(for: group).opacity(0.18))
                .frame(width: GroupLayout.rowTile, height: GroupLayout.rowTile)
                .overlay(
                    // The owner's chosen icon, or the group's initial — which is what this row showed
                    // before a group could be restyled.
                    Group {
                        if let icon = group.iconName, !icon.isEmpty {
                            Image(systemName: GroupAppearance.icon(for: group))
                                .font(.sfTitleS)
                        } else {
                            Text(String(group.name.prefix(1)).uppercased())
                                .font(.sfTitleS)
                        }
                    }
                    .foregroundStyle(GroupAppearance.tint(for: group))
                )
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: Spacing.s1) {
                HStack(spacing: Spacing.s2) {
                    Text(group.name)
                        .font(.sfBodyEmph)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)

                    // Unread chat, from this group's own read markers. Decorative: the row already names
                    // the group, and the badge below carries the state the student needs to act on.
                    if viewModel.hasUnreadChat(group, for: me) {
                        Circle()
                            .fill(ColorTokens.error)
                            .frame(width: Spacing.s2, height: Spacing.s2)
                            .accessibilityHidden(true)
                    }
                }

                Text(viewModel.memberCount(group))
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                if let session = viewModel.nextSessionText(group) {
                    Text(session)
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Spacer(minLength: Spacing.s2)

            if viewModel.isLive(group) {
                SFBadge(
                    title: viewModel.liveNowTitle,
                    systemImage: "dot.radiowaves.left.and.right",
                    tint: ColorTokens.error,
                    emphasis: .solid,
                    ink: ColorTokens.onError
                )
            }
        }
        .padding(.vertical, Spacing.s2)
        // Deleting a group is the OWNER's act — it destroys the chat and everything shared in it for
        // every member — so the swipe is offered only where `isHost` says this student owns it. A
        // member's way out is "Leave group" on the board, which leaves the group standing for
        // everyone else.
        .swipeActions(edge: .trailing) {
            if group.isHost(uid: meUid, named: me) {
                Button(role: .destructive) {
                    Task { await viewModel.delete(group) }
                } label: {
                    Label(L10n.commonDelete.string, systemImage: "trash")
                }
            }
        }
    }

    // MARK: Empty state

    private var emptyState: some View {
        VStack(spacing: Spacing.s3) {
            Text(viewModel.emptyTitle)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            Text(viewModel.emptyBody)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            Text(viewModel.usageTitle)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            // The two ways in, side by side: create a group, or join one with a code.
            HStack(spacing: Spacing.s3) {
                SFPrimaryButton(title: viewModel.newGroupTitle) { beginCreating() }
                secondaryButton(title: viewModel.joinButtonTitle) { isJoining = true }
            }
            .padding(.top, Spacing.s2)
        }
        // Capped and centred: no container, no fill, no stroke — the copy and the two buttons sit
        // directly on the navy, and on an iPad the column stays readable instead of stretching.
        .frame(maxWidth: Layout.maxContentWidth, alignment: .center)
        .padding(Layout.screenMargin)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        // `.contain`, not `.combine`: the two buttons stay reachable controls.
        .accessibilityElement(children: .contain)
    }

    /// A secondary, bordered action — the design system has no secondary button, so this composes one
    /// from tokens rather than shipping a second filled button that competes with Create.
    private func secondaryButton(title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity)
                .padding(.vertical, Spacing.s3)
                .frame(minHeight: Layout.minTouchTarget)
                .background(
                    ColorTokens.surfaceVariant,
                    in: .rect(cornerRadius: Radius.m)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: Radius.m)
                        .stroke(ColorTokens.outline, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }

    // MARK: Create

    private var createSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s6) {
                    SFTextField(
                        label: viewModel.nameLabel,
                        text: $viewModel.name,
                        placeholder: viewModel.namePlaceholder,
                        submitLabel: .done,
                        autocorrectionDisabled: false,
                        onSubmit: { Task { await create() } }
                    )

                    // The sheet's own name is what the preview seeds from, so the tile shows the colour
                    // this group will actually get before anything is chosen.
                    GroupAppearancePreview(
                        name: viewModel.name,
                        iconName: newIconName,
                        colorName: newColorName
                    )

                    GroupIconPicker(label: GroupCopy.iconHeading, selection: $newIconName)
                    GroupColourPicker(label: GroupCopy.colourHeading, selection: $newColorName)

                    if let limitMessage = viewModel.limitMessage {
                        Text(limitMessage)
                            .font(.sfCallout)
                            .foregroundStyle(ColorTokens.warningText)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    SFPrimaryButton(
                        title: viewModel.createTitle,
                        isLoading: viewModel.isCreating,
                        isEnabled: viewModel.canCreateAnotherGroup
                            && !viewModel.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                        action: { Task { await create() } },
                        loadingTitle: viewModel.creatingTitle
                    )
                }
                .padding(Layout.screenMargin)
                .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .background { ColorTokens.surface.ignoresSafeArea() }
            .navigationTitle(viewModel.newGroupTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.commonCancel.string) { isCreating = false }
                }
            }
        }
    }

    /// Opens the create sheet with any previous refusal cleared, so the message a student sees is
    /// about the attempt in front of them rather than an older one.
    private func beginCreating() {
        viewModel.clearLimitMessage()
        // A reopened sheet starts from the defaults rather than from the last group's look.
        newIconName = nil
        newColorName = nil
        isCreating = true
    }

    private func create() async {
        await viewModel.create(ownerName: me, iconName: newIconName, colorName: newColorName)
        // The sheet closes only when a group was actually made: a refusal by the plan's ceiling keeps
        // it open, with the message beside the field the student was filling in.
        if viewModel.error == nil && viewModel.limitMessage == nil { isCreating = false }
    }

    // MARK: Join (I09)

    private var joinSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s6) {
                    Text(viewModel.joinTitle)
                        .font(.sfTitleM)
                        .foregroundStyle(ColorTokens.textPrimary)

                    codeEntry

                    if let joinError = viewModel.joinError {
                        Text(joinError)
                            .font(.sfCallout)
                            .foregroundStyle(ColorTokens.error)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    SFPrimaryButton(
                        title: viewModel.joinButtonTitle,
                        isLoading: viewModel.isJoining,
                        isEnabled: viewModel.code.count == 6,
                        action: { join() },
                        loadingTitle: viewModel.joiningTitle
                    )
                }
                .padding(Layout.screenMargin)
                .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .background { ColorTokens.surface.ignoresSafeArea() }
            .navigationTitle(viewModel.joinTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.commonCancel.string) {
                        viewModel.clearJoinError()
                        isJoining = false
                    }
                }
            }
        }
    }

    /// I09's six boxes.
    ///
    /// One hidden `TextField` holds the real input and six boxes draw it, the standard way to get
    /// the six-box look without six focusable fields fighting over the keyboard. The keyboard is
    /// raised by tapping anywhere on the row, which is why the boxes own the tap gesture.
    private var codeEntry: some View {
        ZStack {
            HStack(spacing: Spacing.s2) {
                ForEach(0..<6, id: \.self) { index in
                    codeBox(at: index)
                }
            }
            .allowsHitTesting(false)

            // The real input sits ON TOP of the boxes, as tall as they are and with clear text, so a
            // tap anywhere on the boxes lands on the field itself and raises the keyboard.
            TextField("", text: $viewModel.code)
                .keyboardType(.asciiCapable)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .focused($isCodeFocused)
                .foregroundStyle(.clear)
                .tint(.clear)
                .frame(maxWidth: .infinity)
                .frame(height: Spacing.s12)
                .onChange(of: viewModel.code) { _, newValue in
                    let cleaned = newValue.uppercased().filter { $0.isLetter || $0.isNumber }
                    viewModel.code = String(cleaned.prefix(6))
                }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(viewModel.codeLabel)
        .accessibilityValue(viewModel.code.isEmpty ? viewModel.codePlaceholder : viewModel.code)
        // The keyboard is up as soon as the sheet opens, so the student can type straight away.
        .task {
            try? await Task.sleep(for: .milliseconds(500))
            isCodeFocused = true
        }
    }

    private func codeBox(at index: Int) -> some View {
        let characters = Array(viewModel.code)
        return Text(index < characters.count ? String(characters[index]) : "")
            .font(.sfMono)
            .foregroundStyle(ColorTokens.textPrimary)
            .frame(maxWidth: .infinity)
            .frame(height: Spacing.s12)
            .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
            .overlay(
                RoundedRectangle(cornerRadius: Radius.m)
                    .stroke(ColorTokens.outline, lineWidth: 1)
            )
    }

    private func join() {
        Task {
            await viewModel.join(as: me)
            if viewModel.joinError == nil && viewModel.code.isEmpty { isJoining = false }
        }
    }
}

// MARK: - Previews

#Preview("I08 Groups: with groups") {
    NavigationStack {
        GroupListView(
            store: InMemoryGroupStore(seededWith: [
                StudyGroup(
                    name: "Database revision",
                    members: [
                        GroupMember(name: "Sara Ali", isOwner: true, isOnline: true),
                        GroupMember(name: "Omar", isOnline: true),
                    ],
                    messages: [GroupMessage(senderName: "Omar", text: "Anyone free at 6?")],
                    nextSessionAt: .now.addingTimeInterval(1800)
                ),
            ]),
            materials: InMemoryMaterialStore(),
            quizzes: InMemoryQuizStore(),
            me: "Sara Ali"
        )
    }
}

#Preview("I08 Groups: empty") {
    NavigationStack {
        GroupListView(
            store: InMemoryGroupStore(),
            materials: InMemoryMaterialStore(),
            quizzes: InMemoryQuizStore(),
            me: "Sara Ali"
        )
    }
}
