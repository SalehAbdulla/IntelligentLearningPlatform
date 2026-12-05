import SwiftUI

struct SummaryFolderSheet: View {

    @State private var viewModel: SummaryFolderPickerViewModel
    @State private var isCreating = false

    @Environment(\.dismiss) private var dismiss
    @FocusState private var isNameFieldFocused: Bool

    private let onSaved: (String) -> Void

    init(
        summaryID: String,
        summaryTitle: String,
        store: any FolderStore,
        userName: String,
        onSaved: @escaping (String) -> Void = { _ in }
    ) {
        _viewModel = State(initialValue: SummaryFolderPickerViewModel(
            summaryID: summaryID,
            summaryTitle: summaryTitle,
            store: store,
            userName: userName
        ))
        self.onSaved = onSaved
    }

    var body: some View {
        NavigationStack {
            List {
                if let error = viewModel.error {
                    Section {
                        SFErrorBanner(error: error, onRecover: { Task { await viewModel.load() } })
                    }
                }

                Section {
                    if viewModel.isLoading && viewModel.folders.isEmpty {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                    } else if viewModel.isEmpty {
                        Text(SummaryCopy.folderEmpty)
                            .font(.sfCallout)
                            .foregroundStyle(ColorTokens.textSecondary)
                    } else if viewModel.hasNoMatches {
                        Text(SummaryCopy.folderNoMatches(viewModel.query))
                            .font(.sfCallout)
                            .foregroundStyle(ColorTokens.textSecondary)
                    } else {
                        ForEach(viewModel.rows) { row in
                            folderRow(row)
                        }
                    }
                }

                Section {
                    if isCreating {
                        createField
                    } else {
                        createRow
                    }
                } footer: {
                    Text(SummaryCopy.folderFooter)
                }
            }
            .searchable(
                text: $viewModel.query,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: Text(SummaryCopy.folderSearch)
            )
            .navigationTitle(SummaryCopy.folderTitle)
            .safeAreaInset(edge: .bottom) {
                bottomActions
            }
            .task { await viewModel.load() }
        }
        .presentationDragIndicator(.visible)
    }

    private var createRow: some View {
        Button {
            isCreating = true
        } label: {
            VStack(alignment: .leading, spacing: Spacing.s1) {
                Label(SummaryCopy.folderCreateRow, systemImage: "plus")
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                Text(SummaryCopy.folderCreateRowSubtitle)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
            }
            .padding(.leading, Spacing.s2)
            .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
            .overlay(alignment: .leading) {
                accent(isActive: true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }

    private var createField: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            HStack(spacing: Spacing.s3) {
                TextField(SummaryCopy.folderNewPlaceholder, text: $viewModel.newFolderName)
                    .focused($isNameFieldFocused)
                    .submitLabel(.done)
                    .onSubmit { create() }
                    .onAppear { isNameFieldFocused = true }
                Button(SummaryCopy.folderCreate) {
                    create()
                }
                .font(.sfCallout.weight(.semibold))
                .frame(minWidth: Layout.minTouchTarget, minHeight: Layout.minTouchTarget)
                .disabled(!viewModel.canCreate)
            }

            if let message = viewModel.validationMessage {
                Label(message, systemImage: "exclamationmark.circle.fill")
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.error)
            }
        }
    }

    private var bottomActions: some View {
        VStack(spacing: Spacing.s2) {
            if let selected = viewModel.selectedRow, selected.isShared {
                Label(
                    SummaryCopy.folderSharedWarning(members: selected.memberCount, folder: selected.folder.name),
                    systemImage: "person.2.fill"
                )
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.warningText)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
            }

            Button(SummaryCopy.folderSaveHere) {
                Task {
                    if await viewModel.saveToSelected(), let name = viewModel.addedFolderName {
                        finish(name)
                    }
                }
            }
            .buttonStyle(SummaryPrimaryButtonStyle())
            .disabled(!viewModel.canSaveHere)

            Button(L10n.commonCancel.string) {
                dismiss()
            }
            .buttonStyle(SummarySecondaryButtonStyle(outlined: true))
        }
        .padding(.horizontal, Layout.screenMargin + Spacing.s3)
        .padding(.vertical, Spacing.s3)
        .background(.bar)
    }

    private func folderRow(_ row: SummaryFolderPickerViewModel.Row) -> some View {
        let isSelected = viewModel.selectedFolderID == row.id
        return Button {
            viewModel.select(row)
        } label: {
            HStack(spacing: Spacing.s3) {
                VStack(alignment: .leading, spacing: Spacing.s1) {
                    Text(row.folder.name)
                        .font(.sfBodyEmph)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .lineLimit(2)
                    Text(subtitle(for: row))
                        .font(.sfFootnote)
                        .foregroundStyle(row.canAdd ? ColorTokens.textSecondary : ColorTokens.warningText)
                }

                Spacer(minLength: 0)

                trailingMark(for: row, isSelected: isSelected)
            }
            .padding(.leading, Spacing.s2)
            .frame(minHeight: Layout.minTouchTarget)
            .overlay(alignment: .leading) {
                accent(isActive: row.isSelectable)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!row.isSelectable || viewModel.isWorking)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(row.folder.name), \(subtitle(for: row))")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityHint(row.isSelectable ? SummaryCopy.folderSelectHint : "")
    }

    @ViewBuilder
    private func trailingMark(for row: SummaryFolderPickerViewModel.Row, isSelected: Bool) -> some View {
        if isSelected {
            badge(SummaryCopy.folderSelected)
        } else if row.alreadyContains {
            Image(systemName: "checkmark")
                .foregroundStyle(ColorTokens.successText)
                .accessibilityHidden(true)
        } else if !row.canAdd {
            Image(systemName: "lock.fill")
                .foregroundStyle(ColorTokens.textTertiary)
                .accessibilityHidden(true)
        } else if row.isShared {
            badge(SummaryCopy.folderSharedBadge)
        }
    }

    private func badge(_ title: String) -> some View {
        Text(title)
            .font(.sfCaption.weight(.semibold))
            .foregroundStyle(ColorTokens.onPrimaryContainer)
            .padding(.horizontal, Spacing.s2)
            .padding(.vertical, Spacing.s1)
            .background(ColorTokens.primaryContainer, in: .capsule)
    }

    private func accent(isActive: Bool) -> some View {
        Capsule()
            .fill(isActive ? ColorTokens.success : ColorTokens.outline)
            .frame(width: 3)
            .padding(.vertical, Spacing.s1)
            .offset(x: -Spacing.s2)
            .accessibilityHidden(true)
    }

    private func subtitle(for row: SummaryFolderPickerViewModel.Row) -> String {
        if row.alreadyContains {
            return SummaryCopy.folderAlready
        }
        if !row.canAdd {
            return SummaryCopy.folderViewOnly
        }
        return row.isShared ? SummaryCopy.folderMembersSee(row.memberCount) : SummaryCopy.folderPrivateRow(items: row.itemCount)
    }

    private func create() {
        isNameFieldFocused = false
        Task {
            await viewModel.createAndAdd()
            if viewModel.error == nil, viewModel.validationMessage == nil, let name = viewModel.addedFolderName {
                finish(name)
            }
        }
    }

    private func finish(_ folderName: String) {
        AccessibilityNotification.Announcement(SummaryCopy.folderAdded(folderName)).post()
        onSaved(folderName)
        dismiss()
    }
}
