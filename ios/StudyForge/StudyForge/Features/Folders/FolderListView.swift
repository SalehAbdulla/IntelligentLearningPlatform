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

    init(store: any FolderStore, materials: any MaterialStore, ownerName: String) {
        self.store = store
        self.materials = materials
        self.ownerName = ownerName
        _viewModel = State(initialValue: FolderListViewModel(store: store, me: ownerName))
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
        .alert(viewModel.renameTitle, isPresented: $isRenaming) {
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
                        FolderDetailView(folderId: folder.id, store: store, materials: materials, me: ownerName)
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

            VStack(alignment: .leading, spacing: Spacing.s1) {
                Text(folder.name)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .lineLimit(2)

                Text("\(viewModel.memberCount(folder)) · \(viewModel.itemCount(folder))")
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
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
        }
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