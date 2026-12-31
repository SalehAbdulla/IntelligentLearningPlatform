import SwiftUI

/// Chooses which key points survive before a summary is recreated. At least one always does.
struct SummaryRecreateSheet: View {

    let keyPoints: [String]
    let allowance: String?
    let onRecreate: (Set<Int>) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var kept: Set<Int>

    init(keyPoints: [String], allowance: String?, onRecreate: @escaping (Set<Int>) -> Void) {
        self.keyPoints = keyPoints
        self.allowance = allowance
        self.onRecreate = onRecreate
        _kept = State(initialValue: Set(keyPoints.indices))
    }

    private var removedCount: Int { keyPoints.count - kept.count }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(Array(keyPoints.enumerated()), id: \.offset) { index, point in
                        row(index: index, point: point)
                    }
                } header: {
                    Text(SummaryCopy.recreateInstructions)
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .textCase(nil)
                } footer: {
                    Text(kept.count == 1 ? SummaryCopy.recreateMinimum : SummaryCopy.recreateFooter)
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textSecondary)
                }
            }
            .scrollContentBackground(.hidden)
            .background(SummaryBackdrop())
            .navigationTitle(SummaryCopy.recreateTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.commonCancel.string) { dismiss() }
                }
            }
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: Spacing.s2) {
                    Button(SummaryCopy.recreateConfirm(removing: removedCount)) {
                        onRecreate(kept)
                        dismiss()
                    }
                    .buttonStyle(SummaryPrimaryButtonStyle())
                    .disabled(removedCount == 0)

                    if let allowance {
                        Text(allowance)
                            .font(.sfFootnote)
                            .foregroundStyle(ColorTokens.textSecondary)
                            .monospacedDigit()
                    }
                }
                .padding(.horizontal, Layout.screenMargin + Spacing.s3)
                .padding(.vertical, Spacing.s3)
                .background(.bar)
            }
        }
        .sensoryFeedback(.selection, trigger: kept)
        .presentationDragIndicator(.visible)
    }

    private func row(index: Int, point: String) -> some View {
        let isKept = kept.contains(index)
        let isLastKept = isKept && kept.count == 1
        return Button {
            guard !isLastKept else { return }
            if isKept {
                kept.remove(index)
            } else {
                kept.insert(index)
            }
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.s3) {
                Image(systemName: isKept ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isKept && !isLastKept ? ColorTokens.primary : ColorTokens.textTertiary)
                    .accessibilityHidden(true)
                Text(point)
                    .font(.sfCallout)
                    .foregroundStyle(isKept ? ColorTokens.textPrimary : ColorTokens.textSecondary)
                    .strikethrough(!isKept)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(minHeight: Layout.minTouchTarget)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isKept ? .isSelected : [])
        .accessibilityHint(isLastKept ? SummaryCopy.recreateMinimum : "")
    }
}
