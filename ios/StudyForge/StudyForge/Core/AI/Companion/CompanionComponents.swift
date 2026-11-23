import SwiftUI

enum CompanionLayout {
    static let margin = Layout.screenMargin + Spacing.s3
}


struct CompanionCitationChip: View {
    let citation: Citation
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(CompanionCopy.citeChip(citation.pageLabel ?? CompanionCopy.source), systemImage: "doc.text")
                .font(.sfCaption.weight(.semibold))
                .foregroundStyle(ColorTokens.primary)
                .padding(.horizontal, Spacing.s3)
                .frame(minHeight: 28)
                .background(ColorTokens.primary.opacity(0.12), in: .capsule)
                .frame(minHeight: Layout.minTouchTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(CompanionCopy.citationAccessibility(citation.materialTitle, citation.pageLabel ?? CompanionCopy.source))
    }
}

struct CompanionLevelPicker: View {
    @Binding var level: AnswerLevel
    var isDisabled = false

    var body: some View {
        Picker(CompanionCopy.levelLabel, selection: $level) {
            ForEach(AnswerLevel.allCases) { level in
                Text(CompanionCopy.levelTitle(level)).tag(level)
            }
        }
        .pickerStyle(.segmented)
        .disabled(isDisabled)
    }
}

struct CompanionGroundedBadge: View {
    let isGrounded: Bool

    var body: some View {
        Label(isGrounded ? CompanionCopy.grounded : CompanionCopy.notGrounded,
              systemImage: isGrounded ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
            .font(.sfCaption.weight(.semibold))
            .foregroundStyle(isGrounded ? ColorTokens.successText : ColorTokens.warningText)
            .padding(.horizontal, Spacing.s2)
            .frame(minHeight: 24)
            .background((isGrounded ? ColorTokens.success : ColorTokens.warning).opacity(0.16), in: .capsule)
    }
}

struct CompanionTypewriter: View {
    let text: String
    let animates: Bool

    @State private var visible = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Text(animates && !reduceMotion ? String(text.prefix(visible)) + (visible < text.count ? "▍" : "") : text)
            .font(.sfCallout)
            .foregroundStyle(ColorTokens.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
            .textSelection(.enabled)
            .task(id: text) {
                guard animates, !reduceMotion else { return }
                visible = 0
                let step = max(1, text.count / 120)
                while visible < text.count {
                    try? await Task.sleep(for: .milliseconds(16))
                    if Task.isCancelled { return }
                    visible = min(text.count, visible + step)
                }
            }
            .accessibilityLabel(text)
    }
}
