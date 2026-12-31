//
//  FolderDetailView.swift
//  StudyForge
//
//  I02 + I04 + I06 — `82_Folder_Detail_{M4}` (docs/03 §I, P0). Items and members, with per-member
//  permissions and an invite sheet.
//

import SwiftUI

// Accessibility: item and member rows hide their decorative glyphs, the owner row's lock and the
// per-member permission menu are labelled, and the add-item and add-member sheets are labelled fields
// and a labelled segmented control.

struct FolderDetailView: View {

    enum Tab: String, CaseIterable, Identifiable {
        case items
        case activity
        case members
        var id: String { rawValue }
    }

    @State private var viewModel: FolderDetailViewModel
    @State private var tab: Tab = .items
    @State private var isAddingItem = false

    /// The classmate picker, built from the folder's own members when the sheet opens.
    ///
    /// Held as state rather than rebuilt per render: its search results and selection must survive a
    /// redraw, and it must be seeded from the folder's CURRENT members so the exclusions are right.
    @State private var memberPicker: FolderMemberPickerViewModel? = nil

    /// Whether the classmate picker sheet is up.
    @State private var isPickingMembers = false

    /// Whether the edit-appearance sheet is up, and the two values being edited.
    @State private var isEditingAppearance = false
    @State private var appearanceColor: FolderColor = .default
    @State private var appearanceIcon: FolderIcon = .default

    // Item management: the item awaiting a delete confirmation, and the item-selection mode —
    // the same interaction the folder list uses.
    @State private var itemToDelete: FolderItem?
    @State private var isConfirmingDelete = false
    @State private var isSelecting = false
    @State private var selection: Set<String> = []
    @State private var isConfirmingBulkDelete = false

    // The add-item sheet's list of library materials, and the picker's typed-name fallback field.
    @State private var availableMaterials: [Material] = []
    @State private var memberName = ""

    /// Dismisses this screen — how the missing-folder state returns to the list.
    @Environment(\.dismiss) private var dismiss

    /// The Library, held so a tapped item can resolve the material it points at. The detail screen
    /// already reads it through the view model; this is the same store, for the item destination.
    private let materials: any MaterialStore

    /// The signed-in student, kept here as well as on the view model because the course's study group is
    /// created by a collaborator OUTSIDE this screen's own logic — see `createStudyGroup()`.
    private let me: String
    private let meUid: String?

    /// Where a course's study group is written. Defaulted to the on-device store the group screens use,
    /// so a course's group appears in the group list beside every other group.
    private let groups: any GroupStore

    /// What the last "Create study group" said, shown under the button.
    ///
    /// INLINE rather than in an alert, deliberately: this screen's `body` already carries three sheets, a
    /// toolbar and two confirmation dialogs, and a twelfth modifier on one expression is exactly what made
    /// F09's board fail to type-check. One line of text under the button says the same thing for free.
    @State private var studyGroupMessage: String?

    init(
        folderId: String,
        store: any FolderStore,
        materials: any MaterialStore,
        me: String,
        meUid: String? = nil,
        directory: any FolderMemberDirectory = UnavailableFolderMemberDirectory(),
        courses: any FolderCourseProvider = UnavailableFolderCourseProvider(),
        groups: any GroupStore = FileGroupStore()
    ) {
        self.materials = materials
        self.me = me
        self.meUid = meUid
        self.groups = groups
        _viewModel = State(initialValue: FolderDetailViewModel(
            folderId: folderId,
            folders: store,
            materials: materials,
            me: me,
            meUid: meUid,
            directory: directory,
            courses: courses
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
            } else if let folder = viewModel.folder {
                content(folder)
            } else if viewModel.isMissing {
                // `.empty` — the id did not resolve to a stored folder. It was deleted, or it is no
                // longer accessible; either way the screen must say so and offer the way back to the
                // list rather than showing stale content or nothing at all.
                missingFolderState
            } else {
                // `.idle` — nothing requested yet. Show progress so the screen is never blank before
                // the first load lands.
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(ColorTokens.surface)
        .navigationTitle(viewModel.folder?.name ?? "")
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.load() }
        .sheet(isPresented: $isAddingItem) { addItemSheet }
        .sheet(isPresented: $isPickingMembers) { memberPickerSheet }
        .sheet(isPresented: $isEditingAppearance) { appearanceSheet }
        .toolbar {
            // Editing the folder's look is the OWNER's, matching the mockup; the write itself is
            // still gated in the view model. Hidden while selecting, so selection mode keeps its own
            // controls.
            if viewModel.role == .owner, !isSelecting {
                ToolbarItem(placement: .primaryAction) {
                    Button { beginEditingAppearance() } label: {
                        Image(systemName: "paintpalette")
                    }
                    .accessibilityLabel(viewModel.appearanceEditTitle)
                }
            }

            // Selection is an ITEMS-tab concern, so the controls are scoped to it.
            if tab == .items, !viewModel.items.isEmpty {
                ToolbarItem(placement: .primaryAction) {
                    Button(isSelecting ? viewModel.doneTitle : viewModel.selectTitle) {
                        isSelecting.toggle()
                        selection.removeAll()
                    }
                }
            }

            if tab == .items, isSelecting, !selection.isEmpty {
                ToolbarItem(placement: .primaryAction) {
                    // A toolbar item is not coloured by `role: .destructive` alone, so the design
                    // system's destructive red is applied explicitly — as the folder list's is.
                    Button(role: .destructive) {
                        isConfirmingBulkDelete = true
                    } label: {
                        Image(systemName: "trash")
                    }
                    .tint(ColorTokens.error)
                    .accessibilityLabel(L10n.commonDelete.string)
                }
            }
        }
        .confirmationDialog(
            L10n.commonDelete.string,
            isPresented: $isConfirmingDelete,
            titleVisibility: .hidden,
            presenting: itemToDelete
        ) { item in
            // `role: .destructive` is the design system's red for a destructive action — the same
            // treatment the folder list's swipe-to-delete already uses. The title is required by the
            // API but hidden, so "Delete" is not stated twice.
            Button(L10n.commonDelete.string, role: .destructive) {
                Task { await viewModel.removeItem(item) }
            }
            Button(L10n.commonCancel.string, role: .cancel) { itemToDelete = nil }
        }
        .confirmationDialog(
            L10n.commonDelete.string,
            isPresented: $isConfirmingBulkDelete,
            titleVisibility: .hidden
        ) {
            Button(L10n.commonDelete.string, role: .destructive) {
                Task { await deleteSelection() }
            }
            Button(L10n.commonCancel.string, role: .cancel) {}
        }
    }

    private func content(_ folder: SharedFolder) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {
                header(folder)

                // The course's one extra action. Drawn only for a COURSE and only for its OWNER; the rule
                // itself is enforced inside `CourseGroupCreator`, not by this being visible.
                if folder.kind == .course, viewModel.role == .owner {
                    courseGroupSection
                }

                Picker(viewModel.itemsTabTitle, selection: $tab) {
                    Text(viewModel.itemsTabTitle).tag(Tab.items)
                    Text(viewModel.activityTabTitle).tag(Tab.activity)
                    Text(viewModel.membersTabTitle).tag(Tab.members)
                }
                .pickerStyle(.segmented)

                switch tab {
                case .items: itemsSection
                case .activity: activitySection
                case .members: membersSection
                }

                // Lets the last row of any tab scroll fully clear of the floating tab bar.
                FolderBottomClearance()
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }

    /// The folder's own mark, its counts, its optional course line and who it is for — so the detail
    /// screen names the folder exactly the way its list row does.
    private func header(_ folder: SharedFolder) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            HStack(spacing: Spacing.s3) {
                // The folder's own mark, on a tinted 52 pt tile, so the detail screen reads as the
                // same object as its list row.
                Image(systemName: folder.icon.symbolName)
                    .font(.sfTitleM)
                    .foregroundStyle(folder.color.color)
                    .frame(width: 52, height: 52)
                    .background(folder.color.color.opacity(0.18), in: .rect(cornerRadius: Radius.l))
                    .accessibilityHidden(true)

                Text("\(viewModel.memberCountTitle(folder.members.count)) · \(viewModel.itemCountTitle(viewModel.items.count))")
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
            }

            // Two chips: the visibility (Public reads as a success tint, Private as neutral) and the
            // linked course by NAME, plus a Read-only chip for a non-member's Public preview.
            HStack(spacing: Spacing.s2) {
                visibilityChip(folder.visibility)

                if let course = courseLine(folder) {
                    SFBadge(
                        title: course.title,
                        systemImage: "graduationcap",
                        tint: course.isUnavailable ? ColorTokens.textTertiary : ColorTokens.primary
                    )
                }

                if viewModel.isReadOnly {
                    SFBadge(title: viewModel.readOnlyTitle, systemImage: "eye", tint: ColorTokens.textSecondary)
                }
            }
        }
    }

    /// The visibility chip: Public is a discoverable success tint; Private is neutral.
    private func visibilityChip(_ visibility: FolderVisibility) -> some View {
        switch visibility {
        case .shared:
            SFBadge(
                title: viewModel.visibilityTitle(.shared),
                systemImage: "globe",
                tint: ColorTokens.successText
            )
        case .privateToOwner:
            SFBadge(
                title: viewModel.visibilityTitle(.privateToOwner),
                systemImage: "lock",
                tint: ColorTokens.textSecondary
            )
        }
    }

    /// The linked-course line, or `nil` when the folder is not linked.
    ///
    /// An unresolvable link reads as unavailable rather than disappearing — the same rule the list row
    /// follows, so the two screens agree.
    private func courseLine(_ folder: SharedFolder) -> (title: String, isUnavailable: Bool)? {
        if viewModel.linkedCourseIsUnavailable(for: folder) {
            return (viewModel.courseUnavailableTitle, true)
        }
        guard let title = viewModel.linkedCourseTitle(for: folder) else { return nil }
        return (title, false)
    }

    // MARK: Items (I02)

    @ViewBuilder
    private var itemsSection: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            if viewModel.canAddItems {
                SFPrimaryButton(title: viewModel.addItemTitle) {
                    isAddingItem = true
                    Task { availableMaterials = await viewModel.availableMaterials() }
                }
            }

            if viewModel.items.isEmpty {
                // A friendly, centred empty state rather than a bare sentence — the same shape the
                // folder list's empty state uses.
                VStack(spacing: Spacing.s2) {
                    Image(systemName: "folder")
                        .font(.sfTitleM)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .accessibilityHidden(true)
                    Text(viewModel.noItemsTitle)
                        .font(.sfTitleM)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(FolderCopy.itemsEmptyHelp)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.vertical, Spacing.s6)
                .accessibilityElement(children: .combine)
            } else {
                ForEach(viewModel.items) { item in
                    if isSelecting {
                        // A toggle, not a swipe: in selection mode a tap chooses the item — the same
                        // interaction the folder list uses.
                        Button { toggleSelection(item) } label: {
                            itemRow(item)
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(selection.contains(item.id) ? .isSelected : [])
                    } else {
                        // The WHOLE row opens the artefact. A reference with nothing to tap is a dead
                        // end, and the row is the only affordance the design gives it.
                        //
                        // Swipe-to-delete is unaffected: it stays on the row beneath this link, and
                        // deleting is also reachable through selection mode, so making the row tappable
                        // removes no way to delete an item.
                        NavigationLink {
                            FolderItemDetailView(item: item, materials: materials)
                        } label: {
                            itemRow(item)
                        }
                    }
                }
            }
        }
    }

    private func itemRow(_ item: FolderItem) -> some View {
        HStack(spacing: Spacing.s3) {
            if isSelecting {
                // The checkmark joins the row rather than replacing the kind glyph, so nothing jumps
                // when the mode changes.
                Image(systemName: selection.contains(item.id) ? "checkmark.circle.fill" : "circle")
                    .font(.sfBody)
                    .foregroundStyle(ColorTokens.primary)
                    .accessibilityHidden(true)
            }

            Image(systemName: item.kind.symbolName)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.primary)
                .frame(width: 36, height: 36)
                .background(ColorTokens.primaryContainer, in: .rect(cornerRadius: Radius.s))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: Spacing.s1) {
                Text(item.title)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                Text(FolderCopy.itemKindTitle(item.kind))
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: Spacing.s2)
        }
        .padding(Spacing.s3)
        .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
        .swipeActions(edge: .trailing) {
            // Deleting an item is a write, so it carries the owner/editor gate the Add-item button
            // uses — `canAddItems` is the predicate the backend rules call `canWrite`. A Viewer or
            // Commenter therefore sees no item action at all, and nothing shows while selecting.
            if !isSelecting, viewModel.canAddItems {
                Button(role: .destructive) {
                    itemToDelete = item
                    isConfirmingDelete = true
                } label: {
                    Label(L10n.commonDelete.string, systemImage: "trash")
                }
                .tint(ColorTokens.error)
            }
        }
    }

    // MARK: Item selection

    private func toggleSelection(_ item: FolderItem) {
        if selection.contains(item.id) {
            selection.remove(item.id)
        } else {
            selection.insert(item.id)
        }
    }

    /// Deletes the selected items, then clears the selection and leaves the mode.
    ///
    /// Only the folder's own references go — the Library materials they point at are untouched.
    private func deleteSelection() async {
        let selected = viewModel.items.filter { selection.contains($0.id) }
        await viewModel.removeItems(selected)
        selection.removeAll()
        isSelecting = false
    }

    // MARK: Members (I04 + I06)

    // MARK: Course study group

    /// The course's "Create study group", with the sentence its result earns.
    ///
    /// The message sits under the button rather than in an alert — see `studyGroupMessage`.
    private var courseGroupSection: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            SFPrimaryButton(title: FolderCopy.courseGroupAction) {
                Task { await createStudyGroup() }
            }

            if let studyGroupMessage {
                Text(studyGroupMessage)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityLabel(studyGroupMessage)
            }
        }
    }

    /// Creates the course's default study group.
    ///
    /// Everything that decides whether this is ALLOWED — that the record is a course, and that the caller
    /// owns it — lives in `CourseGroupCreator`, so the rule is one function the tests can drive rather
    /// than an `if` in a view.
    private func createStudyGroup() async {
        guard let folder = viewModel.folder else { return }
        let outcome = await CourseGroupCreator(groups: groups).createGroup(
            for: folder,
            ownerName: me,
            ownerUid: meUid
        )
        studyGroupMessage = FolderCopy.courseGroupMessage(for: outcome)
    }

    @ViewBuilder
    private var membersSection: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            // VISIBILITY is the owner's to change; a member or a non-member sees its value read-only.
            visibilitySection

            // Add member is offered to the OWNER, on BOTH visibilities — member management is a role
            // right, not something a Private folder turns off. HIDDEN rather than disabled for
            // everyone else, because a control they can never use is worse than none.
            if viewModel.canInvite {
                SFPrimaryButton(title: viewModel.addMemberTitle) { openMemberPicker() }
            }

            ForEach(viewModel.members) { member in
                memberRow(member)
            }
        }
    }

    /// The VISIBILITY section: its heading, the Public/Private control for the owner (read-only text
    /// for everyone else), and the helper line that says what the chosen mode means.
    @ViewBuilder
    private var visibilitySection: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            FolderSectionLabel(text: viewModel.visibilityLabel)

            if viewModel.role == .owner {
                // Public first, as the mockup draws it.
                Picker(viewModel.visibilityLabel, selection: visibilityBinding) {
                    Text(viewModel.visibilityTitle(.shared)).tag(FolderVisibility.shared)
                    Text(viewModel.visibilityTitle(.privateToOwner)).tag(FolderVisibility.privateToOwner)
                }
                .pickerStyle(.segmented)
            } else {
                // Only the owner may change the visibility, so everyone else is shown its value as a
                // read-only chip rather than a control.
                visibilityChip(viewModel.folder?.visibility ?? .default)
            }

            Text(viewModel.visibilityHelper)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var visibilityBinding: Binding<FolderVisibility> {
        Binding(
            get: { viewModel.folder?.visibility ?? .default },
            set: { value in Task { await viewModel.setVisibility(value) } }
        )
    }

    private func memberRow(_ member: FolderMember) -> some View {
        HStack(spacing: Spacing.s3) {
            // A 40 pt initials avatar — the same monogram rule `FolderAvatarStack` uses, so a member
            // looks the same here as on a card.
            Text(SFMonogram.initials(from: member.name))
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.onPrimaryContainer)
                .frame(width: FolderLayout.avatar, height: FolderLayout.avatar)
                .background(ColorTokens.primaryContainer, in: .circle)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: Spacing.s1) {
                Text(member.name)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                Text(memberSecondary(member))
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: Spacing.s2)

            if member.isOwner {
                // The owner's access is locked, and says so — a dimmed control with no explanation is
                // the thing the design's "owner row is locked with explanation" guards against.
                Image(systemName: "lock.fill")
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textTertiary)
                    .accessibilityLabel(viewModel.ownerRoleTitle)
            } else if viewModel.canInvite {
                // The role pill is the OWNER's control; a Menu with a chevron says it can be changed.
                permissionMenu(member)
            } else {
                // A member or a non-member cannot manage others, so the role is a read-only pill.
                rolePill(
                    title: viewModel.permissionTitle(member.permission),
                    permission: member.permission,
                    interactive: false
                )
            }
        }
        .padding(Spacing.s3)
        .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
    }

    /// The role pill: blue-tinted for an editor, neutral for everyone else, with a chevron when it
    /// opens the owner's menu.
    private func rolePill(title: String, permission: FolderPermission, interactive: Bool) -> some View {
        let isEditor = permission == .edit
        return HStack(spacing: Spacing.s1) {
            Text(title)
                .font(.sfSubhead.weight(.semibold))
                .lineLimit(1)
            if interactive {
                Image(systemName: "chevron.down")
                    .font(.sfCaption.weight(.semibold))
            }
        }
        .foregroundStyle(isEditor ? ColorTokens.onPrimaryContainer : ColorTokens.textSecondary)
        .padding(.horizontal, Spacing.s3)
        .frame(minHeight: 36)
        .background(
            isEditor ? ColorTokens.primaryContainer : ColorTokens.outline,
            in: .capsule
        )
        .contentShape(.rect)
        .accessibilityLabel(title)
    }

    /// The member's secondary line: "Owner" for the owner, otherwise the role name. The app holds no
    /// email for a member, so the role is the honest second line rather than an invented address.
    private func memberSecondary(_ member: FolderMember) -> String {
        member.isOwner ? viewModel.ownerRoleTitle : viewModel.permissionTitle(member.permission)
    }

    private func permissionMenu(_ member: FolderMember) -> some View {
        Menu {
            ForEach(FolderPermission.allCases) { permission in
                Button(viewModel.permissionTitle(permission)) {
                    Task { await viewModel.setPermission(permission, for: member) }
                }
            }
            Divider()
            Button(L10n.commonDelete.string, role: .destructive) {
                Task { await viewModel.removeMember(member) }
            }
        } label: {
            rolePill(
                title: viewModel.permissionTitle(member.permission),
                permission: member.permission,
                interactive: true
            )
        }
        .accessibilityLabel("\(member.name), \(viewModel.permissionTitle(member.permission))")
    }

    // MARK: Activity (the folder's own log)

    @ViewBuilder
    private var activitySection: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            if viewModel.hasActivity {
                ForEach(viewModel.activity) { event in
                    activityRow(event)
                }
            } else {
                // A folder created before the log existed has nothing recorded, and the screen says
                // exactly that rather than inventing a history. See `FolderActivity`.
                Text(viewModel.activityEmptyTitle)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    /// One activity line: the actor, what they did, the subject when there is one, and when.
    private func activityRow(_ event: FolderActivityEvent) -> some View {
        HStack(alignment: .top, spacing: Spacing.s3) {
            Image(systemName: "clock.arrow.circlepath")
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textSecondary)
                .frame(minWidth: Spacing.s6, alignment: .leading)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: Spacing.s1) {
                Text("\(event.actorName) · \(viewModel.activityActionTitle(event.kind))")
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .lineLimit(2)

                if let detail = event.detail {
                    Text(detail)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .lineLimit(2)
                }

                Text(relativeTime(event.timestamp))
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textTertiary)
            }

            Spacer(minLength: Spacing.s2)
        }
        .padding(Spacing.s3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
        // Read as one statement, so VoiceOver does not announce "·" as four fragments.
        .accessibilityElement(children: .combine)
    }

    /// A relative description of a timestamp — "2 days ago". The same helper the list row uses.
    private func relativeTime(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        return formatter.localizedString(for: date, relativeTo: .now)
    }

    // MARK: Missing folder

    /// The state for a folder that no longer resolves: it was deleted, or it is not accessible.
    ///
    /// Distinct from LOADING and from a read FAILURE — it is a definite answer, so it says what
    /// happened and offers the one useful action, back to the list, rather than a retry that would
    /// return the same answer. No stale folder content is ever shown in its place.
    private var missingFolderState: some View {
        SFErrorBanner(
            error: viewModel.missingFolderError,
            onRecover: { dismiss() },
            recoverTitle: viewModel.backToListTitle
        )
        .padding(Layout.screenMargin)
    }

    /// Opens the classmate picker, seeded from the folder's CURRENT members so the exclusions are
    /// right — see `FolderDetailViewModel.makeMemberPicker()`.
    private func openMemberPicker() {
        memberPicker = viewModel.makeMemberPicker()
        isPickingMembers = true
    }

    // MARK: Edit appearance

    /// The edit-appearance sheet: the SAME colour swatches and icon strip the create sheet draws, so a
    /// folder's look is chosen the one way on both screens.
    private var appearanceSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s6) {
                    FolderColourPicker(label: viewModel.colourLabel, selection: $appearanceColor)
                    FolderIconPicker(label: viewModel.iconLabel, selection: $appearanceIcon)

                    SFPrimaryButton(title: L10n.commonDone.string) {
                        Task { await saveAppearance() }
                    }
                }
                .padding(Layout.screenMargin)
                .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .background(ColorTokens.surface)
            .navigationTitle(viewModel.appearanceEditTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.commonCancel.string) { isEditingAppearance = false }
                }
            }
        }
    }

    /// Seeds the draft from the folder as it is NOW, so the sheet opens on the current look rather than
    /// on the defaults.
    private func beginEditingAppearance() {
        guard let folder = viewModel.folder else { return }
        appearanceColor = folder.color
        appearanceIcon = folder.icon
        isEditingAppearance = true
    }

    private func saveAppearance() async {
        await viewModel.setAppearance(color: appearanceColor, icon: appearanceIcon)
        guard viewModel.error == nil else { return }
        isEditingAppearance = false
    }

    // MARK: Add item sheet

    private var addItemSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s3) {
                    if availableMaterials.isEmpty {
                        Text(viewModel.noItemsTitle)
                            .font(.sfCallout)
                            .foregroundStyle(ColorTokens.textSecondary)
                    } else {
                        ForEach(availableMaterials) { material in
                            Button {
                                Task {
                                    await viewModel.addMaterial(material)
                                    isAddingItem = false
                                }
                            } label: {
                                HStack(spacing: Spacing.s3) {
                                    Image(systemName: material.source.symbolName)
                                        .font(.sfBody)
                                        .foregroundStyle(ColorTokens.primary)
                                    Text(material.title)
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
                    }
                }
                .padding(Layout.screenMargin)
                .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .background(ColorTokens.surface)
            .navigationTitle(viewModel.addItemsSheetTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.commonCancel.string) { isAddingItem = false }
                }
            }
        }
    }

    // MARK: Classmate picker sheet

    /// The invitation flow: search the classmate directory, select several people, choose one
    /// permission — replacing the free-text-only add.
    @ViewBuilder
    private var memberPickerSheet: some View {
        NavigationStack {
            Group {
                if let picker = memberPicker {
                    memberPickerContent(picker)
                } else {
                    ProgressView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .background(ColorTokens.surface)
            .navigationTitle(viewModel.addMemberTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.commonCancel.string) { closeMemberPicker() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(viewModel.addMemberTitle) { confirmInvites() }
                        .disabled(!(memberPicker?.canConfirm ?? false))
                }
            }
        }
    }

    /// Closes the picker and drops its state, so the next open rebuilds the exclusions from the
    /// folder's members as they are THEN — not as they were when it last opened.
    private func closeMemberPicker() {
        isPickingMembers = false
        memberPicker = nil
    }

    /// Sends the selection as invitations, then closes.
    ///
    /// The selection and the permission are read BEFORE the write, so a redraw mid-invite cannot
    /// change what is being sent.
    private func confirmInvites() {
        guard let picker = memberPicker else { return }
        let candidates = picker.selected
        let permission = picker.permission
        Task {
            await viewModel.invite(candidates, permission: permission)
            closeMemberPicker()
        }
    }

    /// The picker's body: a search field, the permission, and the results or an honest empty state.
    @ViewBuilder
    private func memberPickerContent(_ picker: FolderMemberPickerViewModel) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {
                SFTextField(
                    label: picker.searchPlaceholder,
                    text: Binding(get: { picker.query }, set: { picker.query = $0 }),
                    submitLabel: .search,
                    autocorrectionDisabled: true,
                    onSubmit: { Task { await picker.search() } }
                )

                SFSegmentedField(
                    label: picker.permissionLabel,
                    selection: Binding<FolderPermission?>(
                        get: { picker.permission },
                        set: { picker.permission = $0 ?? .view }
                    ),
                    options: FolderPermission.allCases,
                    title: { picker.permissionTitle($0) }
                )

                if picker.isLoading {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                } else if let error = picker.error {
                    SFErrorBanner(error: error, onRecover: { Task { await picker.search() } })
                } else if picker.isEmpty {
                    emptyPickerState(picker)
                } else {
                    VStack(alignment: .leading, spacing: Spacing.s3) {
                        ForEach(picker.results) { candidate in
                            candidateRow(candidate, picker: picker)
                        }
                    }
                }
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .task { await picker.search() }
    }

    /// The picker's empty state, which is honest about WHICH empty it is.
    @ViewBuilder
    private func emptyPickerState(_ picker: FolderMemberPickerViewModel) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Text(picker.emptyTitle)
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textPrimary)

            if let body = picker.emptyBody {
                Text(body)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            // Only when there is no directory AT ALL — not when a search simply matched nobody.
            if picker.isUnfilteredEmpty {
                typedNameFallback
            }
        }
    }

    /// The legacy add-by-name path, offered only when the directory has nothing to search.
    ///
    /// It keeps the capability the picker replaced from being lost entirely while the classmate query
    /// is unavailable. A member added this way has NO uid — the limitation `FolderMember` documents —
    /// so the picker is always tried first.
    private var typedNameFallback: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            SFTextField(
                label: viewModel.memberNameLabel,
                text: $memberName,
                placeholder: viewModel.memberNamePlaceholder,
                error: viewModel.memberError,
                submitLabel: .done,
                autocorrectionDisabled: false,
                onSubmit: {}
            )

            SFPrimaryButton(
                title: viewModel.addMemberTitle,
                isEnabled: !memberName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                action: { Task { await addMemberByName() } }
            )
        }
    }

    private func addMemberByName() async {
        await viewModel.addMember(
            name: memberName,
            permission: memberPicker?.permission ?? .view
        )
        guard viewModel.memberError == nil else { return }
        memberName = ""
    }

    /// One classmate row: a tap toggles the selection.
    private func candidateRow(
        _ candidate: FolderMemberCandidate,
        picker: FolderMemberPickerViewModel
    ) -> some View {
        Button {
            picker.toggle(candidate)
        } label: {
            HStack(spacing: Spacing.s3) {
                Image(systemName: picker.isSelected(candidate) ? "checkmark.circle.fill" : "circle")
                    .font(.sfBody)
                    .foregroundStyle(ColorTokens.primary)
                    .accessibilityHidden(true)

                // The same monogram the folder cards draw, so a classmate looks the same here as they
                // do on a card once invited.
                FolderAvatarStack(names: [candidate.name], maximum: 1)

                Text(candidate.name)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .lineLimit(1)

                Spacer(minLength: Spacing.s2)
            }
            .padding(Spacing.s3)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(candidate.name)
        .accessibilityAddTraits(picker.isSelected(candidate) ? .isSelected : [])
    }

}


// MARK: - Previews

#Preview("I02 Folder detail") {
    NavigationStack {
        FolderDetailView(
            folderId: "preview",
            store: InMemoryFolderStore(seededWith: [
                SharedFolder(
                    id: "preview",
                    name: "Database revision",
                    members: [
                        FolderMember(name: "Sara Ali", permission: .edit, isOwner: true, uid: "uid_sara"),
                        FolderMember(name: "Omar", permission: .comment, uid: "uid_omar"),
                    ],
                    // Point at a REAL library material, so the preview shows a shared item rather
                    // than one the dangling-material filter would hide.
                    items: [
                        FolderItem(
                            kind: .material,
                            referenceId: Material.samples[0].id,
                            title: Material.samples[0].title
                        )
                    ],
                    color: .teal,
                    icon: .flask,
                    linkedCourseId: "cs201",
                    activity: [
                        FolderActivityEvent(
                            kind: .created,
                            actorName: "Sara Ali",
                            actorUid: "uid_sara",
                            timestamp: .now.addingTimeInterval(-86_400 * 4)
                        ),
                        FolderActivityEvent(
                            kind: .itemAdded,
                            actorName: "Sara Ali",
                            actorUid: "uid_sara",
                            detail: Material.samples[0].title,
                            timestamp: .now.addingTimeInterval(-86_400 * 2)
                        ),
                    ]
                )
            ]),
            materials: InMemoryMaterialStore(seededWith: Material.samples),
            me: "Sara Ali",
            meUid: "uid_sara",
            directory: InMemoryFolderMemberDirectory(seededWith: [
                FolderMemberCandidate(uid: "uid_layla", name: "Layla"),
                FolderMemberCandidate(uid: "uid_noor", name: "Noor"),
            ]),
            courses: LibraryFolderCourseProvider(
                materials: InMemoryMaterialStore(seededWith: Material.samples)
            )
        )
    }
}