import SwiftUI

/// The optional focus points of a new summary: type one, add it, and remove any of them again.
struct SummaryFocusPointsEditor: View {

    @Bindable var viewModel: SummaryScreensViewModel
    var isFieldFocused: FocusState<Bool>.Binding

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            header

            Text(SummaryCopy.focusHint)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            if viewModel.hasReachedFocusLimit {
                Label(SummaryCopy.focusLimitReached(SummaryLimits.focusMaxPoints), systemImage: "info.circle")
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                entryRow
            }

            if let error = viewModel.focusError {
                Label(error, systemImage: "exclamationmark.circle.fill")
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.error)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if !viewModel.focusPoints.isEmpty {
                addedPoints
            }
        }
        .sensoryFeedback(.selection, trigger: viewModel.focusPoints.count)
    }

    private var header: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s1))
            : AnyLayout(HStackLayout(spacing: Spacing.s2))
        return layout {
            Text(SummaryCopy.focusTitle)
                .font(.sfFootnote.weight(.semibold))
                .foregroundStyle(ColorTokens.textSecondary)
                .accessibilityAddTraits(.isHeader)
            Text(SummaryCopy.focusOptional)
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textSecondary)
                .padding(.horizontal, Spacing.s2)
                .padding(.vertical, 2)
                .overlay(Capsule().strokeBorder(ColorTokens.outline, lineWidth: 1))
            if !viewModel.focusPoints.isEmpty {
                Text(SummaryCopy.focusCount(viewModel.focusPoints.count, limit: SummaryLimits.focusMaxPoints))
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .monospacedDigit()
                    .frame(maxWidth: .infinity, alignment: dynamicTypeSize.isAccessibilitySize ? .leading : .trailing)
            }
        }
    }

    private var entryRow: some View {
        HStack(spacing: Spacing.s2) {
            TextField(
                "",
                text: $viewModel.focusDraft,
                prompt: Text(SummaryCopy.focusPlaceholder).foregroundStyle(ColorTokens.textTertiary)
            )
            .font(.sfCallout)
            .foregroundStyle(ColorTokens.textPrimary)
            .focused(isFieldFocused)
            .submitLabel(.done)
            .onSubmit {
                // Return adds and keeps the keyboard up for the next point; on an empty field it closes it.
                if viewModel.canAddFocusPoint { add() }
            }
            .accessibilityLabel(SummaryCopy.focusTitle)
            .accessibilityHint(SummaryCopy.focusHint)

            Button(action: add) {
                Label(SummaryCopy.focusAdd, systemImage: "plus")
                    .font(.sfFootnote.weight(.semibold))
                    .foregroundStyle(viewModel.canAddFocusPoint ? ColorTokens.primary : ColorTokens.textTertiary)
                    .frame(minWidth: Layout.minTouchTarget, minHeight: Layout.minTouchTarget)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .fixedSize()
            .disabled(!viewModel.canAddFocusPoint)
            .accessibilityLabel(SummaryCopy.focusAddAccessibility)
        }
        .padding(.leading, Spacing.s4)
        .padding(.trailing, Spacing.s3)
        .frame(minHeight: 52)
        .overlay(
            RoundedRectangle(cornerRadius: Radius.m, style: .continuous)
                .strokeBorder(viewModel.focusError == nil ? ColorTokens.outline : ColorTokens.error, lineWidth: 1)
        )
    }

    private var addedPoints: some View {
        VStack(spacing: 0) {
            ForEach(viewModel.focusPoints, id: \.self) { point in
                HStack(spacing: Spacing.s2) {
                    Text(point)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, Spacing.s2)
                    Button {
                        remove(point)
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(ColorTokens.textSecondary)
                            .frame(minWidth: Layout.minTouchTarget, minHeight: Layout.minTouchTarget)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(SummaryCopy.focusRemove(point))
                }
                .padding(.leading, Spacing.s4)
                if point != viewModel.focusPoints.last {
                    Divider().padding(.leading, Spacing.s4)
                }
            }
        }
        .summaryGlass(strong: true)
    }

    private func add() {
        let point = viewModel.focusDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        let added = withAnimation(Motion.respecting(Motion.quick, reduceMotion: reduceMotion)) {
            viewModel.addFocusPoint()
        }
        AccessibilityNotification.Announcement(added ? SummaryCopy.focusAdded(point) : (viewModel.focusError ?? "")).post()
        let keepsKeyboard = !viewModel.hasReachedFocusLimit
        Task { @MainActor in isFieldFocused.wrappedValue = keepsKeyboard }
    }

    private func remove(_ point: String) {
        withAnimation(Motion.respecting(Motion.quick, reduceMotion: reduceMotion)) {
            viewModel.removeFocusPoint(point)
        }
        AccessibilityNotification.Announcement(SummaryCopy.focusRemoved(point)).post()
    }
}
