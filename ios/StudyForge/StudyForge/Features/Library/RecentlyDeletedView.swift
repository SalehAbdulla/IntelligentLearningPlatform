//
//  RecentlyDeletedView.swift
//  StudyForge
//
//  F02-g — **Recently deleted**: materials the student deleted, restorable until 14 days are up.
//
//  Reached from the Library's "…" menu. Each row shows the title, the material's source icon and how
//  many days are left before it is really deleted, with **Restore** (back to the library) and
//  **Delete now** (red, with a confirmation — it cannot be undone).
//

import SwiftUI

struct RecentlyDeletedView: View {

    @State private var viewModel: RecentlyDeletedViewModel

    /// Shared with the library so a restore/deletion is immediate on both screens.
    private let onChanged: (() -> Void)?

    /// The row armed for "Delete now", waiting for the confirmation dialog.
    @State private var pendingDeleteNow: Material?

    init(
        store: any MaterialStore,
        covers: (any MaterialCoverStore)? = nil,
        now: @escaping () -> Date = { .now },
        onChanged: (() -> Void)? = nil
    ) {
        _viewModel = State(initialValue: RecentlyDeletedViewModel(store: store, covers: covers, now: now))
        self.onChanged = onChanged
    }

    var body: some View {
        Group {
            if viewModel.isEmpty {
                emptyState
            } else {
                list
            }
        }
        .background(ColorTokens.surface)
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.load() }
        .confirmationDialog(
            pendingDeleteNow.map { viewModel.deleteNowConfirmTitle(for: $0) } ?? "",
            isPresented: Binding(
                get: { pendingDeleteNow != nil },
                set: { if !$0 { pendingDeleteNow = nil } }
            ),
            titleVisibility: .visible,
            presenting: pendingDeleteNow
        ) { material in
            Button(viewModel.deleteNowConfirmAction(for: material), role: .destructive) {
                Task {
                    await viewModel.deleteNow(material)
                    onChanged?()
                }
                pendingDeleteNow = nil
            }
            Button(L10n.commonCancel.string, role: .cancel) { pendingDeleteNow = nil }
        } message: { material in
            Text(viewModel.deleteNowConfirmMessage(for: material))
        }
    }

    private var list: some View {
        ScrollView {
            LazyVStack(spacing: Spacing.s3) {
                ForEach(viewModel.items) { material in
                    row(material)
                }
            }
            .padding(.horizontal, Layout.screenMargin)
            .padding(.top, Spacing.s4)
            .padding(.bottom, Spacing.s6)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }

    private func row(_ material: Material) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            HStack(spacing: Spacing.s3) {
                Image(systemName: material.source.symbolName)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .frame(width: 32, height: 32)
                    .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.s))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(material.title)
                        .font(.sfBodyEmph)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .lineLimit(2)
                    Text(viewModel.daysLeftLabel(for: material))
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textSecondary)
                }
                Spacer(minLength: 0)
            }

            HStack(spacing: Spacing.s3) {
                Button(viewModel.restoreTitle) {
                    Task { await viewModel.restore(material); onChanged?() }
                }
                .buttonStyle(.borderedProminent)
                .frame(minHeight: Layout.minTouchTarget)
                .accessibilityLabel("\(viewModel.restoreTitle), \(material.title)")

                Button(role: .destructive) {
                    pendingDeleteNow = material
                } label: {
                    Text(viewModel.deleteNowTitle)
                        .frame(minHeight: Layout.minTouchTarget)
                }
                .buttonStyle(.bordered)
                .tint(ColorTokens.error)
                .accessibilityLabel("\(viewModel.deleteNowTitle), \(material.title)")
            }
        }
        .padding(Spacing.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
    }

    private var emptyState: some View {
        VStack(spacing: Spacing.s3) {
            Image(systemName: "trash")
                .font(.sfTitleL)
                .foregroundStyle(ColorTokens.textSecondary)
                .accessibilityHidden(true)
            Text(viewModel.emptyTitle)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)
            Text(viewModel.emptyBody)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(Layout.screenMargin)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}