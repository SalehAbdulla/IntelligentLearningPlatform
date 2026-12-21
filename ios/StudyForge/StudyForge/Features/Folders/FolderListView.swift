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

    init(
        store: any FolderStore,
        materials: any MaterialStore,
        ownerName: String,
        ownerUid: String? = nil,
        directory: any FolderMemberDirectory = UnavailableFolderMemberDirectory(),
        courses: any FolderCourseProvider = UnavailableFolderCourseProvider()
    ) {
        self.store = store
        self.materials = materials
        self.ownerName = ownerName
        self.ownerUid = ownerUid
        self.directory = directory
        _viewModel = State(initialValue: FolderListViewModel(
            store: store, me: ownerName, meUid: ownerUid, courses: courses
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
            } else if viewModel.isEmpty {
                emptyState
            } else {
                folderList
            }
        }
        .background(ColorTokens.surface)
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !viewModel.folders.isEmpty {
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

            if !isSelecting {
                ToolbarItem(placement: .primaryAction) {
                    Button { isCreating = true } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel(viewModel.newFolderTitle)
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
        .task { await viewModel.load() }
    }

    private var folderList: some View {
        List {
            ForEach(viewModel.folders) { folder in
                if isSelecting {
                    // A toggle, not a push: in selection mode a tap chooses the folder rather than
                    // opening it — F10's collection-list behaviour.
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
                            directory: directory
                        )
                    } label: {
                        row(folder)
                    }
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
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

            // The folder's own icon, tinted with its own colour — the mark the create sheet chose, so
            // a folder is recognisable at a glance and the card matches its detail screen.
            Image(systemName: folder.icon.symbolName)
                .font(.sfBody)
                .foregroundStyle(folder.color.color)
                .frame(minWidth: Spacing.s6, alignment: .leading)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: Spacing.s1) {
                Text(folder.name)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .lineLimit(2)

                Text("\(viewModel.memberCount(folder)) · \(viewModel.itemCount(folder))")
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)

                if let course = courseLine(folder) {
                    Label(course.title, systemImage: "graduationcap")
                        .font(.sfCaption)
                        .foregroundStyle(course.isUnavailable ? ColorTokens.textTertiary : ColorTokens.textSecondary)
                        .lineLimit(1)
                }

                HStack(spacing: Spacing.s2) {
                    // Real members, initials only — see `FolderAvatarStack` for why there is no photo.
                    FolderAvatarStack(names: viewModel.avatarMembers(for: folder).map(\.name))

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
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(viewModel.emptyTitle)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)
            Text(viewModel.emptyBody)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Layout.screenMargin)
        .accessibilityElement(children: .combine)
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

                    colourRow
                    iconRow
                    visibilityRow
                    courseRow

                    SFPrimaryButton(
                        title: viewModel.createTitle,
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
            .background(ColorTokens.surface)
            .navigationTitle(viewModel.newFolderTitle)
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

    /// The colour swatches. Each is a real button with a spoken colour name, because a swatch with no
    /// word reads to VoiceOver as eight identical "button"s.
    private var colourRow: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(viewModel.colourLabel)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)

            HStack(spacing: Spacing.s3) {
                ForEach(FolderColor.allCases) { colour in
                    Button {
                        viewModel.newFolderColor = colour
                    } label: {
                        Circle()
                            .fill(colour.color)
                            .frame(width: 28, height: 28)
                            .overlay {
                                Circle().strokeBorder(
                                    viewModel.newFolderColor == colour
                                        ? ColorTokens.textPrimary
                                        : ColorTokens.outline,
                                    lineWidth: viewModel.newFolderColor == colour ? 3 : 1
                                )
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(colour.spokenName)
                    .accessibilityAddTraits(viewModel.newFolderColor == colour ? .isSelected : [])
                }
            }
        }
    }

    /// The icon strip, drawn from `FolderIcon.allCases` so the set is the model's, not the view's.
    private var iconRow: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(viewModel.iconLabel)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)

            HStack(spacing: Spacing.s3) {
                ForEach(FolderIcon.allCases) { icon in
                    Button {
                        viewModel.newFolderIcon = icon
                    } label: {
                        Image(systemName: icon.symbolName)
                            .font(.sfBody)
                            .foregroundStyle(
                                viewModel.newFolderIcon == icon
                                    ? ColorTokens.primary
                                    : ColorTokens.textSecondary
                            )
                            .frame(width: 28, height: 28)
                            .background(
                                viewModel.newFolderIcon == icon
                                    ? ColorTokens.primaryContainer
                                    : ColorTokens.surfaceVariant,
                                in: .rect(cornerRadius: Radius.s)
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(icon.spokenName)
                    .accessibilityAddTraits(viewModel.newFolderIcon == icon ? .isSelected : [])
                }
            }
        }
    }

    /// Who the folder is for. Two options only, because two are all the rules can enforce — see
    /// `FolderVisibility`.
    private var visibilityRow: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(viewModel.visibilityLabel)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)
                .accessibilityHidden(true)

            Picker(viewModel.visibilityLabel, selection: $viewModel.newFolderVisibility) {
                ForEach(FolderVisibility.allCases) { visibility in
                    Text(viewModel.visibilityTitle(visibility)).tag(visibility)
                }
            }
            .pickerStyle(.segmented)
        }
    }

    /// The optional linked course.
    ///
    /// A `Menu` rather than a `Picker`, because the row must show the CURRENT choice on its own button
    /// and a menu does that without a second label. When there is nothing to link to, the row says so
    /// instead of showing an empty control — see `FolderCourseProvider`.
    private var courseRow: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(viewModel.courseLabel)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)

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