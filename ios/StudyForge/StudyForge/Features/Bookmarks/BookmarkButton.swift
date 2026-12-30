import SwiftUI

/// The reusable F10 control: drop it into any screen to offer "save to a collection".
///
/// WHY A VIEW AND NOT A `Button` PER SCREEN
/// ---------------------------------------
/// I17's save sheet is raised "from any screen", and before this the only screen that raised it
/// was the library, with the button inline. A screen that wanted the same affordance had to copy
/// the presentation logic. This wraps the one control plus its sheet, so a caller needs a single
/// line and cannot get the sheet wrong. The kind is passed in, so a quiz, a deck or a summary
/// uses the identical control — the sheet already handles every `BookmarkKind`.
///
/// The caller supplies the store, so the button works in a preview or a test with an
/// `InMemoryBookmarkStore` exactly as it does against the Firestore-backed one.
struct BookmarkButton: View {

    private let store: any BookmarkStore
    private let kind: BookmarkKind
    private let referenceId: String
    private let itemTitle: String
    private let saveOffline: Bool

    @State private var isPresentingSave = false

    init(
        store: any BookmarkStore,
        kind: BookmarkKind,
        referenceId: String,
        itemTitle: String,
        saveOffline: Bool = false
    ) {
        self.store = store
        self.kind = kind
        self.referenceId = referenceId
        self.itemTitle = itemTitle
        self.saveOffline = saveOffline
    }

    var body: some View {
        Button {
            isPresentingSave = true
        } label: {
            Image(systemName: "bookmark")
                .font(.sfBody)
                .foregroundStyle(ColorTokens.primary)
                .frame(minWidth: Layout.minTouchTarget, minHeight: Layout.minTouchTarget)
        }
        .buttonStyle(.plain)
        // The glyph is the whole control, so the action is named rather than drawn.
        .accessibilityLabel(BookmarkCopy.saveAction)
        .sheet(isPresented: $isPresentingSave) {
            BookmarkSaveSheet(
                store: store,
                kind: kind,
                referenceId: referenceId,
                itemTitle: itemTitle,
                saveOffline: saveOffline
            )
        }
    }
}

// MARK: - Previews

#Preview("F10 Bookmark button") {
    BookmarkButton(
        store: InMemoryBookmarkStore(seededWith: [BookmarkCollection(name: "Exam revision")]),
        kind: .quiz,
        referenceId: "q1",
        itemTitle: "Databases revision quiz"
    )
    .padding(Layout.screenMargin)
    .background(ColorTokens.surface)
}
