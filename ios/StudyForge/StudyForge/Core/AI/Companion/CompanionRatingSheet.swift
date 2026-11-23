import SwiftUI

struct CompanionRatingSheet: View {

    let onSubmit: (Int, [FeedbackReason], String?) async -> Void

    @State private var rating = 3
    @State private var reasons: Set<FeedbackReason> = []
    @State private var comment = ""
    @State private var isSubmitting = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text(CompanionCopy.ratingIntro)
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textSecondary)
                }
                Section(CompanionCopy.ratingQuestion) {
                    HStack(spacing: Spacing.s2) {
                        ForEach(1...5, id: \.self) { value in
                            Button {
                                rating = value
                            } label: {
                                Image(systemName: value <= rating ? "star.fill" : "star")
                                    .font(.title2)
                                    .foregroundStyle(value <= rating ? ColorTokens.warning : ColorTokens.textTertiary)
                                    .frame(minWidth: Layout.minTouchTarget, minHeight: Layout.minTouchTarget)
                            }
                            .buttonStyle(.plain)
                        }
                        Spacer()
                        Text(CompanionCopy.ratingValue(rating))
                            .font(.sfFootnote)
                            .foregroundStyle(ColorTokens.textSecondary)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(CompanionCopy.ratingQuestion)
                    .accessibilityValue(CompanionCopy.stars(rating))
                    .accessibilityAdjustableAction { direction in
                        switch direction {
                        case .increment: rating = min(5, rating + 1)
                        case .decrement: rating = max(1, rating - 1)
                        @unknown default: break
                        }
                    }
                }
                Section(CompanionCopy.whatWentWrong) {
                    ForEach(FeedbackReason.allCases) { reason in
                        Button {
                            if reasons.contains(reason) { reasons.remove(reason) } else { reasons.insert(reason) }
                        } label: {
                            HStack {
                                Label(CompanionCopy.reasonTitle(reason), systemImage: reason.symbolName)
                                    .foregroundStyle(ColorTokens.textPrimary)
                                Spacer()
                                if reasons.contains(reason) {
                                    Image(systemName: "checkmark")
                                        .foregroundStyle(ColorTokens.primary)
                                        .accessibilityHidden(true)
                                }
                            }
                        }
                        .accessibilityAddTraits(reasons.contains(reason) ? .isSelected : [])
                    }
                }
                Section(CompanionCopy.commentLabel) {
                    TextField(CompanionCopy.commentPlaceholder, text: $comment, axis: .vertical)
                        .lineLimit(2...5)
                        .onChange(of: comment) {
                            if comment.count > 300 { comment = String(comment.prefix(300)) }
                        }
                }
            }
            .navigationTitle(CompanionCopy.ratingTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.commonCancel.string) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(CompanionCopy.submitFeedback) {
                        isSubmitting = true
                        Task {
                            await onSubmit(rating, FeedbackReason.allCases.filter { reasons.contains($0) }, comment)
                            isSubmitting = false
                            dismiss()
                        }
                    }
                    .disabled(isSubmitting)
                }
            }
        }
        .interactiveDismissDisabled(isSubmitting)
        .sensoryFeedback(.selection, trigger: rating)
    }
}
