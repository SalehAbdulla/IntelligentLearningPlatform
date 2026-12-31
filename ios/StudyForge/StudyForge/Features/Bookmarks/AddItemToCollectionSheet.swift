//
//  AddItemToCollectionSheet.swift
//  StudyForge
//
//  Lets the student add anything they own to a collection from the collection screen itself:
//  flashcard decks, quizzes, summaries, library files and shared folders. One row taps to save a
//  bookmark of that kind; what is already in the collection is shown ticked and cannot be added twice.
//

import SwiftUI

struct AddItemToCollectionSheet: View {

    private struct Row: Identifiable {
        let kind: BookmarkKind
        let referenceId: String
        let title: String
        var id: String { "\(kind.rawValue):\(referenceId)" }
    }

    @Environment(\.dismiss) private var dismiss
    @State private var kind: BookmarkKind = .deck
    @State private var rows: [BookmarkKind: [Row]] = [:]
    @State private var isLoading = true

    private let decks: any DeckStore
    private let quizzes: (any QuizStore)?
    private let summaries: any SummaryStore
    private let materials: any MaterialStore
    private let folders: any FolderStore
    private let alreadyAdded: Set<String>
    private let onSelect: (BookmarkKind, String, String) async -> Void

    private static let kinds: [BookmarkKind] = [.deck, .quiz, .summary, .material, .folder]

    init(
        decks: any DeckStore,
        quizzes: (any QuizStore)?,
        summaries: any SummaryStore,
        materials: any MaterialStore,
        folders: any FolderStore,
        alreadyAdded: Set<String>,
        onSelect: @escaping (BookmarkKind, String, String) async -> Void
    ) {
        self.decks = decks
        self.quizzes = quizzes
        self.summaries = summaries
        self.materials = materials
        self.folders = folders
        self.alreadyAdded = alreadyAdded
        self.onSelect = onSelect
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: Spacing.s3) {
                kindChips

                Group {
                    if isLoading {
                        ProgressView()
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else if current.isEmpty {
                        emptyState
                    } else {
                        itemList
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background { ColorTokens.surface.ignoresSafeArea() }
            .navigationTitle(String(localized: "Add item"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "Cancel")) { dismiss() }
                }
            }
        }
        .task { await load() }
    }

    private var current: [Row] { rows[kind] ?? [] }

    // MARK: Pieces

    private var kindChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Spacing.s2) {
                ForEach(Self.kinds) { option in
                    Button { kind = option } label: {
                        Text(label(for: option))
                            .font(.sfCallout)
                            .foregroundStyle(ColorTokens.textPrimary)
                            .padding(.horizontal, Spacing.s3)
                            .frame(minHeight: Layout.minTouchTarget)
                            .background(
                                option == kind ? ColorTokens.primary.opacity(0.28) : ColorTokens.surfaceVariant,
                                in: .capsule
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, Layout.screenMargin)
        }
    }

    private var itemList: some View {
        List(current) { row in
            Button {
                Task {
                    await onSelect(row.kind, row.referenceId, row.title)
                    dismiss()
                }
            } label: {
                HStack {
                    Text(row.title)
                        .font(.sfBody)
                        .foregroundStyle(ColorTokens.textPrimary)
                    Spacer()
                    if alreadyAdded.contains(row.id) {
                        Image(systemName: "checkmark")
                            .foregroundStyle(ColorTokens.textSecondary)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .disabled(alreadyAdded.contains(row.id))
            .listRowBackground(Color.clear)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(String(localized: "Nothing here yet"))
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)
            Text(String(localized: "Create or save some first, then add them here."))
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(Layout.screenMargin)
    }

    private func label(for kind: BookmarkKind) -> String {
        switch kind {
        case .deck: return String(localized: "Flashcards")
        case .quiz: return String(localized: "Quizzes")
        case .summary: return String(localized: "Summaries")
        case .material: return String(localized: "Files")
        case .folder: return String(localized: "Folders")
        case .other: return ""
        }
    }

    // MARK: Loading

    /// Each store is read on its own, so one that fails leaves the other tabs usable.
    private func load() async {
        isLoading = true
        defer { isLoading = false }

        var result: [BookmarkKind: [Row]] = [:]

        result[.deck] = ((try? await decks.all()) ?? []).map {
            Row(kind: .deck, referenceId: "\($0.id)", title: $0.title)
        }
        if let quizzes {
            result[.quiz] = ((try? await quizzes.all()) ?? []).map {
                Row(kind: .quiz, referenceId: "\($0.id)", title: $0.title)
            }
        } else {
            result[.quiz] = []
        }
        result[.summary] = ((try? await summaries.all()) ?? []).map {
            Row(kind: .summary, referenceId: "\($0.id)", title: $0.title)
        }
        result[.material] = ((try? await materials.all()) ?? []).map {
            Row(kind: .material, referenceId: "\($0.id)", title: $0.title)
        }
        result[.folder] = ((try? await folders.all()) ?? []).map {
            Row(kind: .folder, referenceId: "\($0.id)", title: $0.name)
        }

        rows = result
    }
}
