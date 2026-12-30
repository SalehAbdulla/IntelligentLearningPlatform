//
//  AddFolderToCollectionSheet.swift
//  StudyForge
//
//  Lists shared folders by name and asks the collection screen to save the chosen reference.
//

import SwiftUI

struct AddFolderToCollectionSheet: View {

    @Environment(\.dismiss) private var dismiss
    @State private var folders: [SharedFolder] = []
    @State private var isLoading = true
    @State private var error: AppError?

    private let folderStore: any FolderStore
    private let onSelect: (SharedFolder) async -> Void

    init(
        folderStore: any FolderStore = FileFolderStore(),
        onSelect: @escaping (SharedFolder) async -> Void
    ) {
        self.folderStore = folderStore
        self.onSelect = onSelect
    }

    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    ProgressView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let error {
                    SFErrorBanner(error: error, onRecover: { Task { await loadFolders() } })
                        .padding(Layout.screenMargin)
                } else if folders.isEmpty {
                    emptyState
                } else {
                    folderList
                }
            }
            .background { ColorTokens.surface.ignoresSafeArea() }
            .navigationTitle(BookmarkCopy.addFolderTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(BookmarkCopy.cancelTitle) { dismiss() }
                }
            }
        }
        .task { await loadFolders() }
    }

    private var folderList: some View {
        List(folders) { folder in
            Button {
                Task {
                    await onSelect(folder)
                    dismiss()
                }
            } label: {
                Text(folder.name)
                    .font(.sfBody)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .listRowBackground(Color.clear)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(ColorTokens.surface)
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(BookmarkCopy.addFolderEmptyTitle)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)
            Text(BookmarkCopy.addFolderEmptyBody)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .padding(Layout.screenMargin)
    }

    private func loadFolders() async {
        isLoading = true
        error = nil
        defer { isLoading = false }

        do {
            folders = try await folderStore.all()
        } catch {
            self.error = AppError.from(error)
        }
    }
}
