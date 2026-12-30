import SwiftUI

/// F10's collection appearance: the colour + icon vocabulary, and the two pickers the create sheet
/// and the "Edit appearance" sheet draw.
///
/// WHY THIS IS NOT F08'S PICKERS
/// -----------------------------
/// `Features/Folders/FolderAppearancePickers.swift` and its `FolderColor`/`FolderIcon` live on the
/// F08 branch and are NOT on this branch. A collection and a folder are different things with
/// different vocabularies, so F10 owns its own small pair here rather than depending on an unmerged
/// feature. The look is deliberately the same: 7 swatches, 7 SF Symbols, 44 pt hit areas.
///
/// The colour is stored as a NAME (e.g. "blue"), never a hex value, so a collection can only ever
/// hold a colour the design system defines — the same discipline F08 uses.

/// A collection's swatch colour, named for storage.
enum BookmarkColor: String, Sendable, CaseIterable, Codable, Identifiable {
    case blue, teal, rose, amber, mint, cyan, lime

    var id: String { rawValue }

    /// What a collection with no chosen colour uses, and what an unknown stored name falls back to.
    static let `default`: BookmarkColor = .blue

    /// The design token this colour resolves to. Never a literal hex in a view.
    var color: Color {
        switch self {
        case .blue: ColorTokens.Subject.blue
        case .teal: ColorTokens.Subject.teal
        case .rose: ColorTokens.Subject.rose
        case .amber: ColorTokens.Subject.amber
        case .mint: ColorTokens.Subject.mint
        case .cyan: ColorTokens.Subject.cyan
        case .lime: ColorTokens.Subject.lime
        }
    }

    /// The spoken colour name, so a swatch is not an unlabelled "button" to VoiceOver.
    var spokenName: String {
        switch self {
        case .blue: "Blue"
        case .teal: "Teal"
        case .rose: "Rose"
        case .amber: "Amber"
        case .mint: "Mint"
        case .cyan: "Cyan"
        case .lime: "Lime"
        }
    }

    /// The colour for a stored name, or the default when the name is `nil` or unrecognised.
    static func named(_ name: String?) -> BookmarkColor {
        name.flatMap(BookmarkColor.init(rawValue:)) ?? .default
    }
}

/// A collection's icon: a short list of SF Symbols that read as "a saved folder of things".
enum BookmarkIcon: String, Sendable, CaseIterable, Codable, Identifiable {
    case bookmark
    case folder
    case book
    case graduationCap = "graduationcap"
    case star
    case clock
    case doc

    var id: String { rawValue }

    static let `default`: BookmarkIcon = .bookmark

    /// The SF Symbol this icon draws. Never a literal in a view.
    var symbolName: String { rawValue }

    /// The spoken icon name, for a picker button's accessibility label.
    var spokenName: String {
        switch self {
        case .bookmark: "Bookmark"
        case .folder: "Folder"
        case .book: "Book"
        case .graduationCap: "Graduation cap"
        case .star: "Star"
        case .clock: "Clock"
        case .doc: "Document"
        }
    }

    /// The icon for a stored name, or the default when the name is `nil` or unrecognised.
    static func named(_ name: String?) -> BookmarkIcon {
        name.flatMap(BookmarkIcon.init(rawValue:)) ?? .default
    }
}

/// The colour swatches. Each is a real button with a spoken colour name; the swatch stays 28 pt so
/// seven fit a row at Dynamic Type, but the TAP TARGET is a 44 pt box around it.
struct BookmarkColourPicker: View {

    let label: String
    @Binding var selection: BookmarkColor

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(label)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)

            HStack(spacing: Spacing.s3) {
                ForEach(BookmarkColor.allCases) { colour in
                    Button {
                        selection = colour
                    } label: {
                        Circle()
                            .fill(colour.color)
                            .frame(width: 28, height: 28)
                            .overlay {
                                Circle().strokeBorder(
                                    selection == colour ? ColorTokens.textPrimary : ColorTokens.outline,
                                    lineWidth: selection == colour ? 3 : 1
                                )
                            }
                            .frame(width: Layout.minTouchTarget, height: Layout.minTouchTarget)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(colour.spokenName)
                    .accessibilityAddTraits(selection == colour ? .isSelected : [])
                }
            }
        }
    }
}

/// The icon strip, drawn from `BookmarkIcon.allCases` so the set is the model's, not the view's.
///
/// The label must read "Icon" (not "Select"), so the control names what is being chosen.
struct BookmarkIconPicker: View {

    let label: String
    @Binding var selection: BookmarkIcon

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(label)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)

            HStack(spacing: Spacing.s3) {
                ForEach(BookmarkIcon.allCases) { icon in
                    Button {
                        selection = icon
                    } label: {
                        Image(systemName: icon.symbolName)
                            .font(.sfBody)
                            .foregroundStyle(
                                selection == icon ? ColorTokens.primary : ColorTokens.textSecondary
                            )
                            .frame(width: 28, height: 28)
                            .background(
                                selection == icon
                                    ? ColorTokens.primaryContainer
                                    : ColorTokens.surfaceVariant,
                                in: .rect(cornerRadius: Radius.s)
                            )
                            .frame(width: Layout.minTouchTarget, height: Layout.minTouchTarget)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(icon.spokenName)
                    .accessibilityAddTraits(selection == icon ? .isSelected : [])
                }
            }
        }
    }
}

// MARK: - Previews

private struct BookmarkAppearancePreview: View {
    @State private var colour: BookmarkColor = .blue
    @State private var icon: BookmarkIcon = .bookmark

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s6) {
            BookmarkColourPicker(label: "Colour", selection: $colour)
            BookmarkIconPicker(label: "Icon", selection: $icon)
        }
        .padding(Layout.screenMargin)
        .background(ColorTokens.surface)
    }
}

#Preview("F10 appearance pickers") {
    BookmarkAppearancePreview()
}
