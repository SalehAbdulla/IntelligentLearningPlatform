
//
//  FolderListView.swift
//  StudyForge
//
//  I01 + I03, `81_Folder_Shared_List_{M4}` (docs/03 §I, P0). The student's shared folders, with a
//  create sheet.
//

import SwiftUI

// Accessibility: the add button is named, the empty state is one statement, and each folder is a
// navigation link that reads its name, member and item counts and its role chip together.

struct FolderListView: View {

    @State private var viewModel: FolderListViewModel
    @State private var isCreating = false

    // Selection mode — F10's collection-list pattern: off by default, so a row tap navigates rather
    // than silently ticking a box.
    @State private var isSelecting = false
    @State private var selection: Set<String> = []

    // Rename and delete state.
    @State private var folderToRename: SharedFolder?
    @State private var renameText = ""
    @State private var isRenaming = false
    @State private var folderToDelete: SharedFolder?
    @State private var isConfirmingDelete = false
    @State private var isConfirmingBulkDelete = false

    private let store: any FolderStore
    private let materials: any MaterialStore
    private let ownerName: String

    /// The signed-in student's Firebase uid, when the app knows it — see `FolderListViewModel`.
    private let ownerUid: String?

    /// The classmate directory the invite picker searches, handed down to the detail screen.
    private let directory: any FolderMemberDirectory

    /// The courses on offer, handed down to the detail screen so its course line resolves the same way
    /// this screen's create sheet does. Defaults to the provider that offers nothing.
    private let courses: any FolderCourseProvider
    private let groups: any GroupStore

    /// The signed-in student's ROLE, so this screen can decide whether to offer "New course".
    ///
    /// Defaulted to `.student` — the role that may not create a course — so an existing call site keeps
    /// compiling AND keeps its behaviour: a student sees no course control at all. Passing a real role is
    /// how a tutor gets one, and it is the caller's job because the session belongs to the shell (see the
    /// note in `CourseCreationPolicy`). The view model re-checks the rule before every write.
    private let role: AppRole

    init(
        store: any FolderStore,
        materials: any MaterialStore,
        ownerName: String,
        ownerUid: String? = nil,
        directory: any FolderMemberDirectory = AdminBackedFolderMemberDirectory(),
        courses: any FolderCourseProvider = UnavailableFolderCourseProvider(),
        role: AppRole = .student,
        groups: any GroupStore = FileGroupStore()
    ) {
        self.store = store
        self.materials = materials
        self.groups = groups
        self.ownerName = ownerName
        self.ownerUid = ownerUid
        self.directory = directory
        self.courses = courses
        self.role = role
        if let ownerUid {
            Task { await AdminBackedFolderMemberDirectory.register(uid: ownerUid, name: ownerName, role: role) }
        }
        _viewModel = State(initialValue: FolderListViewModel(
            store: store, me: ownerName, meUid: ownerUid, courses: courses, role: role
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
            } else if viewModel.showsEmptyState {
                emptyState
            } else {
                folderList
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background { ColorTokens.surface.ignoresSafeArea() }
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !viewModel.visibleFolders.isEmpty {
                ToolbarItem(placement: .primaryAction) {
                    Button(isSelecting ? viewModel.doneTitle : viewModel.selectTitle) {
                        isSelecting.toggle()
                        selection.removeAll()
                    }
                }
            }

            if isSelecting, !selection.isEmpty {
                ToolbarItem(placement: .primaryAction) {
                    // `role: .destructive` on its own does not colour a TOOLBAR item, so the design
                    // system's destructive red is applied explicitly — the same red a row's swipe
                    // action shows.
                    Button(role: .destructive) {
                        isConfirmingBulkDelete = true
                    } label: {
                        Image(systemName: "trash")
                    }
                    .tint(ColorTokens.error)
                    .accessibilityLabel(L10n.commonDelete.string)
                }
            }

            if !isSelecting, viewModel.canCreateForCurrentKind {
                ToolbarItem(placement: .primaryAction) {
                    // ONE control per side, named for what it makes: the "+" on Folders, and a "New course"
                    // action on Courses — which a student never sees, because the view model's rule hides
                    // it here and refuses the write there.
                    if viewModel.kindFilter == .course {
                        Button(viewModel.currentNewTitle) { beginCreate(kind: .course) }
                    } else {
                        Button { beginCreate(kind: .folder) } label: {
                            Image(systemName: "plus")
                        }
                        .accessibilityLabel(viewModel.currentNewTitle)
                    }
                }
            }
        }
        .sheet(isPresented: $isCreating) { createSheet }
        .alert(
            folderToRename.map { viewModel.renameDialogTitle(for: $0) } ?? viewModel.renameTitle,
            isPresented: $isRenaming
        ) {
            // Pre-filled with the folder's CURRENT name, so renaming is editing what is there
            // rather than retyping it.
            TextField("", text: $renameText)
            Button(L10n.commonCancel.string, role: .cancel) { folderToRename = nil }
            Button(viewModel.doneTitle) { Task { await rename() } }
        }
        .confirmationDialog(
            L10n.commonDelete.string,
            isPresented: $isConfirmingDelete,
            titleVisibility: .hidden,
            presenting: folderToDelete
        ) { folder in
            // `role: .destructive` is the design system's red for a destructive action. The title is
            // required by the API but hidden, so "Delete" is not stated twice.
            Button(L10n.commonDelete.string, role: .destructive) {
                Task { await viewModel.delete(folder) }
            }
            Button(L10n.commonCancel.string, role: .cancel) { folderToDelete = nil }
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
        // The folder search reaches PUBLIC folders only. It is LOCAL for now (see
        // `FolderDiscovery`): on this device it finds nothing that is not the student's own, because
        // there is no cross-account folder store yet.
        .searchable(text: $viewModel.searchQuery, prompt: Text(viewModel.searchPlaceholder))
        .onChange(of: viewModel.searchQuery) { _, _ in
            Task { await viewModel.searchPublicFolders() }
        }
        .task { await viewModel.load() }
    }

    private var folderList: some View {
        List {
            // The kind filter, as the list's first row: it is never hidden behind a scroll or a state, so
            // a student always has a way back to the other side.
            Section {
                kindFilterRow
                    .listRowInsets(EdgeInsets(
                        top: Spacing.s2, leading: Layout.screenMargin,
                        bottom: Spacing.s2, trailing: Layout.screenMargin
                    ))
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }

            Section {
                ForEach(viewModel.visibleFolders) { folder in
                    folderRow(folder)
                    .listRowBackground(Color.clear)
                }
            } header: {
                Text(viewModel.myFoldersSection)
            }

            // The results section appears only for a non-empty query.
            if viewModel.hasSearchQuery {
                Section {
                    if viewModel.publicResults.isEmpty {
                        Text(viewModel.noSearchResults)
                            .font(.sfCallout)
                            .foregroundStyle(ColorTokens.textSecondary)
                    } else {
                        ForEach(viewModel.publicResults) { folder in
                            publicResultRow(folder)
                        }
                    }
                } header: {
                    Text(viewModel.publicFoldersSection)
                }
            }

            // Lets the last folder scroll fully clear of the floating tab bar.
            FolderBottomClearance()
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        // Stated on the list as well as on the screen, so it can never fall back to the platform's own
        // list background — near-black in dark mode — behind a transparent scroll view.
        .background(ColorTokens.surface)
    }

    /// One of the student's OWN folders: select in selection mode, otherwise push the detail.
    @ViewBuilder
    private func folderRow(_ folder: SharedFolder) -> some View {
        if isSelecting {
            // A toggle, not a push: in selection mode a tap chooses the folder rather than opening
            // it — F10's collection-list behaviour.
            Button { toggleSelection(folder) } label: {
                row(folder)
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(selection.contains(folder.id) ? .isSelected : [])
        } else {
            NavigationLink {
                FolderDetailView(
                    folderId: folder.id,
                    store: store,
                    materials: materials,
                    me: ownerName,
                    meUid: ownerUid,
                    directory: directory,
                    courses: courses,
                    groups: groups
                )
            } label: {
                row(folder)
            }
        }
    }

    /// A PUBLIC folder found by search. It opens the same detail screen, which resolves the student
    /// as a NON-member and so renders the READ-ONLY preview — no add, no members, no visibility
    /// change. Nothing extra is needed here to make it read-only; the role does it.
    private func publicResultRow(_ folder: SharedFolder) -> some View {
        NavigationLink {
            FolderDetailView(
                folderId: folder.id,
                store: store,
                materials: materials,
                me: ownerName,
                meUid: ownerUid,
                directory: directory,
                courses: courses,
                groups: groups
            )
        } label: {
            row(folder)
        }
    }

    private func row(_ folder: SharedFolder) -> some View {
        HStack(spacing: Spacing.s3) {
            if isSelecting {
                // The checkmark joins the row rather than replacing a glyph, so nothing jumps when
                // the mode changes.
                Image(systemName: selection.contains(folder.id) ? "checkmark.circle.fill" : "circle")
                    .font(.sfBody)
                    .foregroundStyle(ColorTokens.primary)
                    .accessibilityHidden(true)
            }

            // The folder's own icon on a tinted tile — the mark the create sheet chose, so a folder is
            // recognisable at a glance and the row matches its detail screen.
            Image(systemName: folder.icon.symbolName)
                .font(.sfSubhead)
                .foregroundStyle(folder.color.color)
                .frame(width: FolderLayout.rowTile, height: FolderLayout.rowTile)
                .background(folder.color.color.opacity(0.18), in: .rect(cornerRadius: Radius.m))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: Spacing.s1) {
                Text(folder.name)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                Text("\(viewModel.itemCount(folder)) · \(viewModel.memberCount(folder))")
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                if let course = courseLine(folder) {
                    Label(course.title, systemImage: "graduationcap")
                        .font(.sfCaption)
                        .foregroundStyle(course.isUnavailable ? ColorTokens.textTertiary : ColorTokens.textSecondary)
                        .lineLimit(1)
                }

                VStack(alignment: .leading, spacing: Spacing.s1) {
                    FolderVisibilityChip(
                        title: viewModel.visibilityTitle(folder.visibility),
                        visibility: folder.visibility
                    )

                    // Only when the folder has actually recorded something: a legacy folder with no
                    // log shows nothing rather than its creation date dressed up as activity.
                    if let last = viewModel.lastActivity(for: folder) {
                        Text(relativeTime(last))
                            .font(.sfCaption)
                            .foregroundStyle(ColorTokens.textTertiary)
                            .lineLimit(1)
                            .accessibilityLabel("\(viewModel.lastActivityLabel), \(relativeTime(last))")
                    }
                }
            }

            Spacer(minLength: Spacing.s2)

            if let roleTitle = viewModel.roleTitle(for: folder) {
                // The badge shows the STUDENT'S role in this folder, resolved from their own
                // membership. A folder they are not in shows only its counts, never a wrong "Owner".
                SFBadge(
                    title: roleTitle,
                    systemImage: "crown.fill",
                    tint: ColorTokens.onPrimaryContainer,
                    emphasis: .container
                )
            }
        }
        .padding(.vertical, Spacing.s2)
        .swipeActions(edge: .leading) {
            // Renaming and deleting a folder are writes: only an owner or editor sees them, and the
            // view model re-checks the same gate. Nothing shows while selecting.
            if !isSelecting, viewModel.canManage(folder) {
                Button {
                    beginRename(folder)
                } label: {
                    Label(viewModel.renameTitle, systemImage: "pencil")
                }
                .tint(ColorTokens.primary)
            }
        }
        .swipeActions(edge: .trailing) {
            if !isSelecting, viewModel.canManage(folder) {
                Button(role: .destructive) {
                    folderToDelete = folder
                    isConfirmingDelete = true
                } label: {
                    Label(L10n.commonDelete.string, systemImage: "trash")
                }
                .tint(ColorTokens.error)
            }
        }
    }

    // MARK: Row helpers

    /// The linked-course line for a row, or `nil` when the folder is not linked to one.
    ///
    /// An unresolvable link is reported as unavailable rather than dropped — see
    /// `FolderListViewModel.linkedCourseIsUnavailable(_:)`.
    private func courseLine(_ folder: SharedFolder) -> (title: String, isUnavailable: Bool)? {
        if viewModel.linkedCourseIsUnavailable(folder) {
            return (viewModel.courseUnavailableTitle, true)
        }
        guard let title = viewModel.linkedCourseTitle(for: folder) else { return nil }
        return (title, false)
    }

    /// A relative description of a timestamp — "2 days ago".
    ///
    /// `RelativeDateTimeFormatter`, the same helper F09's group list uses, so every relative time in
    /// the app reads the same way and follows the device's locale.
    private func relativeTime(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        return formatter.localizedString(for: date, relativeTo: .now)
    }

    // MARK: Selection, rename, delete

    private func toggleSelection(_ folder: SharedFolder) {
        if selection.contains(folder.id) {
            selection.remove(folder.id)
        } else {
            selection.insert(folder.id)
        }
    }

    /// Opens the rename alert pre-filled with the folder's current name.
    private func beginRename(_ folder: SharedFolder) {
        folderToRename = folder
        renameText = folder.name
        isRenaming = true
    }

    private func rename() async {
        guard let folder = folderToRename else { return }
        await viewModel.rename(folder, to: renameText)
        folderToRename = nil
    }

    /// Deletes everything ticked, in one pass, then leaves selection mode.
    private func deleteSelection() async {
        let selected = viewModel.folders.filter { selection.contains($0.id) }
        await viewModel.delete(selected)
        selection.removeAll()
        isSelecting = false
    }

    private var emptyState: some View {
        VStack(spacing: Spacing.s6) {
            // The filter stays at the top, so the other side is always reachable.
            kindFilterRow
                .frame(maxWidth: Layout.maxContentWidth)

            VStack(spacing: Spacing.s3) {
                Image(systemName: viewModel.kindFilter.symbolName)
                    .font(.sfDisplayL)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .accessibilityHidden(true)
                Text(viewModel.emptyStateTitle)
                    .font(.sfTitleM)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                Text(viewModel.emptyStateBody)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                // Offered only where it can work: a folder always, a course only for a tutor or an admin.
                if viewModel.canCreateForCurrentKind {
                    SFPrimaryButton(title: viewModel.createActionTitle(for: viewModel.kindFilter)) {
                        beginCreate(kind: viewModel.kindFilter)
                    }
                }
            }
            .frame(maxWidth: Layout.maxContentWidth)
            .frame(maxHeight: .infinity)
        }
        .padding(Layout.screenMargin)
        // Fills the whole screen, so the navy background behind it covers every edge: a view that
        // only sizes to its content leaves the rest of the screen to the system's black.
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        // `.contain`, not `.combine`: the Create button stays a reachable control.
        .accessibilityElement(children: .contain)
    }

    // MARK: Create

    /// The `Folders | Courses` filter.
    ///
    /// Drawn as the list's first row AND above the empty state, so it is reachable in both — a filter a
    /// student could not switch back would be a trap. The selection lives on the view model, so the
    /// screen, the create sheet's wording and the write gate all read one value.
    private var kindFilterRow: some View {
        Picker(viewModel.kindFilterLabel, selection: $viewModel.kindFilter) {
            Text(viewModel.kindFilterTitle(.folder)).tag(FolderKind.folder)
            Text(viewModel.kindFilterTitle(.course)).tag(FolderKind.course)
        }
        .pickerStyle(.segmented)
        // Fills the column explicitly, so the control can never size to its two labels and end up
        // narrower — or wider — than the list row around it.
        .frame(maxWidth: .infinity)
        .accessibilityLabel(viewModel.kindFilterLabel)
    }

    /// Opens the create sheet for a KIND, recording what it will make before it opens.
    ///
    /// One entry point for both sides, so the sheet's title, its field label and its primary button can
    /// never disagree with the control that opened it.
    private func beginCreate(kind: FolderKind) {
        viewModel.newFolderKind = kind
        isCreating = true
    }

    private var createSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s6) {
                    SFTextField(
                        // The field is named for what is being made: a folder's name, or a course's.
                        label: viewModel.nameFieldLabel(for: viewModel.newFolderKind),
                        text: $viewModel.name,
                        placeholder: viewModel.nameFieldPlaceholder(for: viewModel.newFolderKind),
                        submitLabel: .done,
                        autocorrectionDisabled: false,
                        onSubmit: { Task { await create() } }
                    )
                    // The field fills the sheet's content width rather than sizing to its placeholder.
                    .frame(maxWidth: .infinity, alignment: .leading)

                    colourRow
                    iconRow
                    visibilityRow
                    // NOT offered for a course: a course already IS the course, and asking it to link to
                    // another would be a control with no meaning.
                    if viewModel.newFolderKind == .folder {
                        courseRow
                    }

                    SFPrimaryButton(
                        title: viewModel.createActionTitle(for: viewModel.newFolderKind),
                        isLoading: viewModel.isCreating,
                        isEnabled: !viewModel.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                        action: { Task { await create() } },
                        loadingTitle: viewModel.creatingTitle
                    )
                }
                .padding(Layout.screenMargin)
                .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .background { ColorTokens.surface.ignoresSafeArea() }
            .navigationTitle(viewModel.newTitle(for: viewModel.newFolderKind))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.commonCancel.string) { isCreating = false }
                }
            }
            // The optional course list is resolved when the sheet opens, so the picker is populated by
            // the time the student reaches it — and a source that offers nothing simply leaves the row
            // saying so.
            .task { await viewModel.loadCourseOptions() }
        }
    }

    // MARK: Create-sheet pickers

    /// The colour swatches — the shared `FolderColourPicker`, so the create sheet and the detail
    /// screen's edit-appearance sheet draw one control rather than two that can drift apart.
    private var colourRow: some View {
        FolderColourPicker(label: viewModel.colourLabel, selection: $viewModel.newFolderColor)
    }

    /// The icon strip — the shared `FolderIconPicker`, the same reasoning as `colourRow`.
    private var iconRow: some View {
        FolderIconPicker(label: viewModel.iconLabel, selection: $viewModel.newFolderIcon)
    }

    /// Who the folder is for. Two options only, because two are all the rules can enforce — see
    /// `FolderVisibility`.
    private var visibilityRow: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            FolderSectionLabel(text: viewModel.visibilityLabel)

            Picker(viewModel.visibilityLabel, selection: $viewModel.newFolderVisibility) {
                // Private first (the default), as the mockup draws it.
                Text(viewModel.visibilityTitle(.privateToOwner)).tag(FolderVisibility.privateToOwner)
                Text(viewModel.visibilityTitle(.shared)).tag(FolderVisibility.shared)
            }
            .pickerStyle(.segmented)
            // Fills the sheet's content width explicitly, so the control can never be sized by its own
            // two labels and end up narrower — or wider — than the column around it.
            .frame(maxWidth: .infinity)

            // What the chosen mode means — the same helper the detail screen shows, so the two
            // screens describe Public/Private identically.
            Text(viewModel.visibilityHelper(viewModel.newFolderVisibility))
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// The optional linked course.
    ///
    /// A `Menu` rather than a `Picker`, because the row must show the CURRENT choice on its own button
    /// and a menu does that without a second label. When there is nothing to link to, the row says so
    /// instead of showing an empty control — see `FolderCourseProvider`.
    private var courseRow: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            FolderSectionLabel(text: viewModel.courseLabel)

            if viewModel.courseOptions.isEmpty {
                Text(viewModel.courseUnavailableTitle)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Menu {
                    Button(viewModel.noCourseTitle) { viewModel.newFolderCourseId = nil }
                    ForEach(viewModel.courseOptions) { course in
                        Button(course.title) { viewModel.newFolderCourseId = course.id }
                    }
                } label: {
                    HStack(spacing: Spacing.s2) {
                        Text(selectedCourseTitle ?? viewModel.noCourseTitle)
                            .font(.sfBody)
                            .foregroundStyle(ColorTokens.textPrimary)
                            .lineLimit(1)
                        Spacer(minLength: Spacing.s2)
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.sfCaption)
                            .foregroundStyle(ColorTokens.textSecondary)
                    }
                    .padding(Spacing.s3)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
                }
                .accessibilityLabel(viewModel.courseLabel)
            }
        }
    }

    /// The title of the course the create sheet has selected, or `nil` when none is.
    private var selectedCourseTitle: String? {
        viewModel.courseOptions.first { $0.id == viewModel.newFolderCourseId }?.title
    }

    private func create() async {
        await viewModel.create(ownerName: ownerName)
        if viewModel.error == nil { isCreating = false }
    }
}

// MARK: - Previews

#Preview("I01 Shared folders: empty") {
    NavigationStack {
        FolderListView(
            store: InMemoryFolderStore(),
            materials: InMemoryMaterialStore(seededWith: Material.samples),
            ownerName: "Sara Ali"
        )
    }
}
