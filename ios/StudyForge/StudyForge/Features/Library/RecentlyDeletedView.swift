//
//  RecentlyDeletedView.swift
//  StudyForge
//
//  F02-g — **Recently deleted**: materials the student deleted, restorable until 14 days are up.
//
//  Reached from the Library's "…" menu and from Profile. Each row is the library's own card shape —
//  the same 44 pt tile (a cover when the material has one, its type glyph otherwise), the title, a
//  one-line subtitle — with the days-left pill and two actions: **Restore** (primary, back to the
//  library) and **Delete now** (red, with a confirmation — it cannot be undone).
//
//  WHY THE ROWS MIRROR THE LIBRARY'S CARD
//  --------------------------------------
//  The student sees these items in exactly this shape one screen earlier, in the library. A
//  different row here would read as a different object, not the same material put aside. So this
//  file reuses the library's row recipe rather than inventing a second list style, and the empty
//  state keeps the library's "designed state, not a blank screen" rule (docs/04 §8).
//

import SwiftUI

struct RecentlyDeletedView: View {

    @State private var viewModel: RecentlyDeletedViewModel

    /// Shared with the library so a restore/deletion is immediate on both screens.
    private let onChanged: (() -> Void)?

    /// The row armed for "Delete now", waiting for the confirmation dialog.
    @State private var pendingDeleteNow: Material?

    /// The title of the material most recently restored, so the confirmation reads back the one
    /// that came back rather than a generic "done".
    @State private var restoredTitle: String?

    /// The material currently being restored — the Restore button shows a spinner for that row.
    @State private var restoringId: String?

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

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
                if let error = viewModel.error {
                    SFErrorBanner(error: error) {
                        Task { await viewModel.load() }
                    }
                    .padding(.bottom, Spacing.s1)
                }

                if let restoredTitle {
                    restoredBanner(restoredTitle)
                }

                ForEach(viewModel.items) { material in
                    row(material)
                }
            }
            .padding(.horizontal, Layout.screenMargin)
            .padding(.top, Layout.rootTopInset)
            .padding(.bottom, Spacing.s6)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
            .animation(Motion.standard, value: viewModel.items.map(\.id))
        }
    }

    /// The confirmation that a material came back — a quiet banner, not an alert, so the row that
    /// just disappeared does not hand the student a dialog to dismiss (same rule as `SFErrorBanner`).
    private func restoredBanner(_ title: String) -> some View {
        Label {
            Text(L10n.libraryTrashRestored.string)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textPrimary)
        } icon: {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(ColorTokens.successText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Spacing.s4)
        .padding(.vertical, Spacing.s3)
        .background(ColorTokens.successText.opacity(0.12), in: .rect(cornerRadius: Radius.m))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title), \(L10n.libraryTrashRestored.string)")
    }

    /// One material, as the library draws it: the leading tile, title, subtitle — then the
    /// days-left pill and the two actions below.
    private func row(_ material: Material) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {

            HStack(spacing: Spacing.s3) {
                leadingTile(material)

                VStack(alignment: .leading, spacing: Spacing.s1) {
                    Text(material.title)
                        .font(.sfBodyEmph)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)

                    // The days-left pill sits under the title, not beside it: trailing it squeezed
                    // the title to a third of the row (the library's old two-line bug), and the
                    // deadline is a caption for the whole card rather than a peer of the name.
                    HStack(spacing: Spacing.s2) {
                        Text(material.source.title)
                            .font(.sfCaption)
                            .foregroundStyle(ColorTokens.textSecondary)
                            .lineLimit(1)

                        daysLeftBadge(material)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            actions(material)
        }
        .padding(Spacing.s3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .sfElevation(.card, radius: Radius.l)
    }

    /// The 44 pt tile: a cover where the material has one, its type glyph otherwise — the
    /// library's `leadingTile`, kept in step by copying its recipe.
    @ViewBuilder
    private func leadingTile(_ material: Material) -> some View {
        if let data = viewModel.cover(for: material), let image = UIImage(data: data) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: Layout.minTouchTarget, height: Layout.minTouchTarget)
                .clipShape(.rect(cornerRadius: Radius.s))
                .overlay {
                    RoundedRectangle(cornerRadius: Radius.s)
                        .strokeBorder(ColorTokens.outline, lineWidth: 1)
                }
                .accessibilityHidden(true)
        } else {
            Image(systemName: material.source.symbolName)
                .font(.sfBody)
                .foregroundStyle(ColorTokens.primary)
                .frame(width: Layout.minTouchTarget, height: Layout.minTouchTarget)
                .background(ColorTokens.primaryContainer, in: .rect(cornerRadius: Radius.s))
                .accessibilityHidden(true)
        }
    }

    /// "Deletes in N days" as a pill under the title, so the consequence sits with the card's
    /// caption instead of in a second line under the buttons.
    private func daysLeftBadge(_ material: Material) -> some View {
        let label = viewModel.daysLeftLabel(for: material)
        return Label(label, systemImage: "clock")
            .font(.sfCaption)
            .foregroundStyle(ColorTokens.warningText)
            .padding(.horizontal, Spacing.s2)
            .padding(.vertical, Spacing.s1)
            .frame(minHeight: 28)
            .background(ColorTokens.warningText.opacity(0.14), in: Capsule())
            .lineLimit(1)
            .accessibilityLabel(label)
    }

    @ViewBuilder
    private func actions(_ material: Material) -> some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(spacing: Spacing.s2) {
                restoreButton(material)
                deleteNowButton(material)
            }
        } else {
            HStack(spacing: Spacing.s3) {
                restoreButton(material)
                deleteNowButton(material)
            }
        }
    }

    private func restoreButton(_ material: Material) -> some View {
        Button {
            Task { await restore(material) }
        } label: {
            ZStack {
                Text(viewModel.restoreTitle)
                    .font(.sfBodyEmph)
                    .opacity(restoringId == material.id ? 0 : 1)
                if restoringId == material.id {
                    ProgressView().tint(ColorTokens.onError)
                }
            }
            .foregroundStyle(ColorTokens.onError)
            .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget)
            .background(ColorTokens.primaryFill, in: .rect(cornerRadius: Radius.m, style: .continuous))
        }
        .buttonStyle(.sfPress)
        .disabled(restoringId != nil)
        .opacity(restoringId == nil || restoringId == material.id ? 1 : 0.4)
        .accessibilityLabel("\(viewModel.restoreTitle), \(material.title)")
    }

    private func deleteNowButton(_ material: Material) -> some View {
        Button(role: .destructive) {
            pendingDeleteNow = material
        } label: {
            Text(viewModel.deleteNowTitle)
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.error)
                .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget)
                .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: Radius.m, style: .continuous)
                        .strokeBorder(ColorTokens.hairline, lineWidth: 1)
                }
        }
        .buttonStyle(.sfPress)
        .disabled(restoringId != nil)
        .opacity(restoringId == nil ? 1 : 0.4)
        .accessibilityLabel("\(viewModel.deleteNowTitle), \(material.title)")
    }

    /// Restores one material and shows the confirmation for the one that came back.
    private func restore(_ material: Material) async {
        restoringId = material.id
        defer { restoringId = nil }
        await viewModel.restore(material)
        guard viewModel.error == nil else { return }
        restoredTitle = material.title
        onChanged?()
        // The banner is a confirmation, not a dialog: it withdraws on its own after a beat.
        try? await Task.sleep(nanoseconds: 2_500_000_000)
        if restoredTitle == material.title { restoredTitle = nil }
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: Spacing.s4) {
            VStack(alignment: .leading, spacing: Spacing.s2) {
                Image(systemName: "trash")
                    .font(.sfTitleL)
                    .foregroundStyle(ColorTokens.primary)
                    .frame(width: Spacing.s12, height: Spacing.s12)
                    .background(ColorTokens.primaryContainer, in: .rect(cornerRadius: Radius.l, style: .continuous))
                    .accessibilityHidden(true)

                Text(viewModel.emptyTitle)
                    .font(.sfTitleM)
                    .foregroundStyle(ColorTokens.textPrimary)

                Text(viewModel.emptyBody)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
        }
        .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
        .padding(Layout.screenMargin)
        .sfElevation(.card, radius: Radius.l)
        .padding(Layout.screenMargin)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

// MARK: - Previews

#Preview("Recently deleted: with items") {
    NavigationStack {
        RecentlyDeletedView(
            store: InMemoryMaterialStore(seededWith: [
                Material(
                    title: "Lecture 4: Normalisation",
                    source: .pdf,
                    text: "Normalisation removes redundancy.",
                    archivedAt: .now.addingTimeInterval(-86_400)
                ),
                Material(
                    title: "Big-O cheat sheet",
                    source: .text,
                    text: "Binary search is O(log n).",
                    archivedAt: .now.addingTimeInterval(-86_400 * 12)
                ),
            ])
        )
    }
}

#Preview("Recently deleted: empty") {
    NavigationStack {
        RecentlyDeletedView(store: InMemoryMaterialStore())
    }
}