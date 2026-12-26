//
//  FolderItemDetailView.swift
//  StudyForge
//
//  F08 — where a tapped folder item goes.
//
//  WHY F08 DRAWS THIS ITSELF, FOR NOW
//  ---------------------------------
//  A folder item is a REFERENCE: it holds an artefact's id and a snapshot of its title, and the
//  artefact itself lives in an owner's own store. Opening it therefore means resolving that id, and
//  there is no app-wide navigation router in this codebase to hand the id to — the deep-link router
//  docs/04 §5 sketches (`DeepLinkRouter`) does not exist yet, and building one is not this lane's.
//  So F08 owns a SMALL destination for the one kind it can actually resolve today: a `.material`,
//  which the folder screen already holds a `MaterialStore` for.
//
//  WHAT IT DOES NOT PRETEND
//  -----------------------
//  A `.deck`, `.summary` or `.quiz` reference belongs to a store this screen has no access to, so it
//  says the item cannot be opened here rather than navigating somewhere invented. That is the
//  documented integration gap: when a shared router lands, this view is what it replaces.
//
//  The material's own content is real — read from the store the folder already reads — so nothing
//  here is a mock-up. A material deleted from the Library between the list and the tap resolves to
//  nothing, and that is shown as an unavailable item, not as a blank screen.
//

import SwiftUI

struct FolderItemDetailView: View {

    let item: FolderItem
    let materials: any MaterialStore

    @State private var state: LoadState<Material> = .idle

    var body: some View {
        Group {
            if let material = state.value {
                content(material)
            } else if state.error != nil || isUnavailable {
                unavailable
            } else {
                // `.idle` — the read has not landed yet. Progress, so the screen is never blank.
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(ColorTokens.surface)
        .navigationTitle(item.title)
        .navigationBarTitleDisplayMode(.inline)
        .task { await load() }
    }

    /// True when there is nothing behind this reference: a kind F08 cannot resolve, or a material
    /// the Library no longer has.
    private var isUnavailable: Bool {
        if item.kind != .material { return true }
        if case .empty = state { return true }
        return false
    }

    private func content(_ material: Material) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s4) {

                Label(material.source.title, systemImage: material.source.symbolName)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)

                if material.hasNoText {
                    // An honest empty state: the file was read and had no text in it.
                    Text(L10n.folderNoItems.string)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textSecondary)
                } else {
                    Text(material.text)
                        .font(.sfBody)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }

    /// The state for a reference nothing resolves to.
    ///
    /// It renders the catalogue's own "you don't have access to this" copy rather than a generic
    /// failure, because from the client's side a deleted artefact and one it may not read are the same
    /// denial — and unlike a blank screen it says something.
    private var unavailable: some View {
        SFErrorBanner(error: .notPermitted)
            .padding(Layout.screenMargin)
    }

    private func load() async {
        // Only a material can be resolved from here — see the note at the top of the file.
        guard item.kind == .material else {
            state = .empty
            return
        }

        state = .loading
        do {
            guard let material = try await materials.material(id: item.referenceId) else {
                state = .empty
                return
            }
            state = .loaded(material)
        } catch {
            state = .failed(AppError.from(error))
        }
    }
}

// MARK: - Previews

#Preview("Folder item — material") {
    NavigationStack {
        FolderItemDetailView(
            item: FolderItem(
                kind: .material,
                referenceId: Material.samples[0].id,
                title: Material.samples[0].title
            ),
            materials: InMemoryMaterialStore(seededWith: Material.samples)
        )
    }
}

#Preview("Folder item — unavailable") {
    NavigationStack {
        FolderItemDetailView(
            item: FolderItem(kind: .material, referenceId: "gone", title: "Deleted lecture"),
            materials: InMemoryMaterialStore()
        )
    }
}
