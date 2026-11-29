import SwiftUI

enum CompanionInk {
    static let onSuccess = ColorTokens.onAccent
    static let onWarning = ColorTokens.onAccent
    static let onPrimary = Color(light: 0xFFFFFF, dark: 0x0F172A)
    static let onError = Color(light: 0xFFFFFF, dark: 0x0F172A)
}

struct CompanionStopButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.sfSubhead.weight(.semibold))
            .foregroundStyle(CompanionInk.onError)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(ColorTokens.error, in: .rect(cornerRadius: Radius.m))
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}

enum CompanionLayout {
    static let margin = Layout.screenMargin + Spacing.s3

    static func quoted(_ text: String, locale: Locale = .current) -> String {
        (locale.quotationBeginDelimiter ?? "“") + text + (locale.quotationEndDelimiter ?? "”")
    }
}

struct CompanionSendButton: View {
    let isEnabled: Bool
    let action: () -> Void

    @ScaledMetric(relativeTo: .title) private var size: CGFloat = 34

    var body: some View {
        Button(action: action) {
            Image(systemName: "arrow.up.circle.fill")
                .font(.system(size: size))
                .foregroundStyle(isEnabled ? ColorTokens.primary : ColorTokens.outline)
                .frame(minWidth: Layout.minTouchTarget, minHeight: Layout.minTouchTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .accessibilityLabel(CompanionCopy.ask)
    }
}

struct CompanionCitationChip: View {
    let citation: Citation
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(CompanionCopy.citeChip(citation.pageLabel ?? CompanionCopy.source))
                .font(.sfCaption.weight(.semibold))
                .foregroundStyle(CompanionInk.onSuccess)
                .lineLimit(1)
                .padding(.horizontal, Spacing.s4)
                .frame(minHeight: 28)
                .background(ColorTokens.success, in: .capsule)
                .frame(minHeight: Layout.minTouchTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(CompanionCopy.citationAccessibility(citation.materialTitle, citation.pageLabel ?? CompanionCopy.source))
        .accessibilityHint(CompanionCopy.citationHint)
    }
}

struct CompanionLevelPicker: View {
    @Binding var level: AnswerLevel
    var isDisabled = false

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                Picker(CompanionCopy.levelLabel, selection: $level) { options }
                    .pickerStyle(.menu)
            } else {
                Picker(CompanionCopy.levelLabel, selection: $level) { options }
                    .pickerStyle(.segmented)
            }
        }
        .disabled(isDisabled)
    }

    private var options: some View {
        ForEach(AnswerLevel.allCases) { level in
            Text(CompanionCopy.levelTitle(level)).tag(level)
        }
    }
}

struct CompanionGroundedBadge: View {
    let isGrounded: Bool

    var body: some View {
        Label(isGrounded ? CompanionCopy.grounded : CompanionCopy.notGrounded,
              systemImage: isGrounded ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
            .font(.sfCaption.weight(.semibold))
            .foregroundStyle(isGrounded ? CompanionInk.onSuccess : CompanionInk.onWarning)
            .padding(.horizontal, Spacing.s3)
            .frame(minHeight: 26)
            .background(isGrounded ? ColorTokens.success : ColorTokens.warning, in: .capsule)
    }
}

struct CompanionTypewriter: View {
    let text: String
    let animates: Bool

    @State private var visible = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver

    private var isAnimating: Bool { animates && !reduceMotion && !voiceOver }

    var body: some View {
        Text(verbatim: isAnimating ? String(text.prefix(visible)) + (visible < text.count ? "▍" : "") : text)
            .font(.sfCallout)
            .foregroundStyle(ColorTokens.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
            .textSelection(.enabled)
            .task(id: text) {
                guard isAnimating else { return }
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

struct CompanionSectionHeader: View {
    let title: String
    var trailing: String?

    var body: some View {
        HStack {
            Text(title)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            if let trailing {
                Text(trailing)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
            }
        }
    }
}
