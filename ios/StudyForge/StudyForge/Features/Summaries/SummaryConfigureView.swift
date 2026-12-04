import SwiftUI

struct SummaryConfigureView: View {

    @Bindable var viewModel: SummaryScreensViewModel
    let onClose: () -> Void

    @FocusState private var isFocusFieldActive: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {
                HStack {
                    Button(L10n.commonCancel.string, action: onClose)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.primary)
                        .frame(minWidth: Layout.minTouchTarget, minHeight: Layout.minTouchTarget, alignment: .leading)
                    Spacer()
                }

                VStack(alignment: .leading, spacing: Spacing.s1) {
                    Text(SummaryCopy.configureTitle)
                        .font(.sfTitleL)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    Text(viewModel.fileName)
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .lineLimit(2)
                    Text(viewModel.materialSizeLine)
                        .font(.sfCaption)
                        .foregroundStyle(viewModel.materialError == nil ? ColorTokens.textSecondary : ColorTokens.error)
                        .monospacedDigit()
                }

                SummaryOptionPicker(
                    title: L10n.summaryLengthLabel.string,
                    options: SummaryLength.allCases,
                    selection: $viewModel.length,
                    optionTitle: { $0.optionTitle }
                )

                SummaryOptionPicker(
                    title: L10n.summaryStyleLabel.string,
                    options: SummaryStyle.allCases,
                    selection: $viewModel.style,
                    optionTitle: { $0.optionTitle }
                )

                if OutputLanguage.allCases.count > 1 {
                    SummaryOptionPicker(
                        title: L10n.summaryLanguageLabel.string,
                        options: OutputLanguage.allCases,
                        selection: $viewModel.language,
                        optionTitle: { $0.optionTitle }
                    )
                } else {
                    languageRow
                }

                focusField

                if let error = viewModel.error {
                    SFErrorBanner(
                        error: error,
                        onRecover: recoverAction(for: error),
                        recoverTitle: recoverTitle(for: error)
                    )
                }

                VStack(spacing: Spacing.s2) {
                    Button(L10n.summaryGenerate.string) {
                        isFocusFieldActive = false
                        _ = viewModel.generate()
                    }
                    .buttonStyle(SummaryPrimaryButtonStyle())
                    .disabled(!viewModel.canGenerate)

                    if let materialError = viewModel.materialError {
                        Label(materialError, systemImage: "exclamationmark.circle.fill")
                            .font(.sfFootnote)
                            .foregroundStyle(ColorTokens.error)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .fixedSize(horizontal: false, vertical: true)
                    } else if viewModel.isMaterialNearLimit {
                        Label(SummaryCopy.materialNearLimit(maximum: SummaryLimits.maximumSourceWords), systemImage: "clock")
                            .font(.sfFootnote)
                            .foregroundStyle(ColorTokens.warningText)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    if viewModel.showsCloudAllowance {
                        Text(SummaryCopy.allowance(remaining: viewModel.remainingToday, limit: viewModel.dailyLimit))
                            .font(.sfFootnote)
                            .foregroundStyle(ColorTokens.textSecondary)
                            .monospacedDigit()
                    } else {
                        Label(viewModel.predictedEngine.badgeTitle, systemImage: viewModel.predictedEngine.symbolName)
                            .font(.sfFootnote)
                            .foregroundStyle(ColorTokens.textSecondary)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.top, Spacing.s12 - Spacing.s6)

                SummarySavedList(
                    summaries: viewModel.savedSummaries,
                    isLoading: viewModel.isLoadingSaved,
                    loadFailed: viewModel.savedLoadFailed,
                    onOpen: { saved in
                        isFocusFieldActive = false
                        viewModel.open(saved)
                    },
                    onRetry: { Task { await viewModel.loadSaved() } }
                )
            }
            .padding(.horizontal, Layout.screenMargin + Spacing.s3)
            .padding(.bottom, Spacing.s6)
        }
        .scrollDismissesKeyboard(.interactively)
    }

    private func recoverAction(for error: AppError) -> (() -> Void)? {
        switch error {
        case .materialUnreadable, .notPermitted, .onDeviceAIUnavailable:
            return { viewModel.dismissError() }
        default:
            return { _ = viewModel.generate() }
        }
    }

    private func recoverTitle(for error: AppError) -> String? {
        switch error {
        case .materialUnreadable, .notPermitted, .onDeviceAIUnavailable:
            return L10n.commonDone.string
        default:
            return nil
        }
    }

    private var languageRow: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(L10n.summaryLanguageLabel.string)
                .font(.sfFootnote.weight(.semibold))
                .foregroundStyle(ColorTokens.textSecondary)
            Text(viewModel.language.optionTitle)
                .font(.sfFootnote.weight(.semibold))
                .foregroundStyle(ColorTokens.textPrimary)
                .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget)
                .summaryGlass(cornerRadius: 10)
            Text(SummaryCopy.languageNote)
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textSecondary)
        }
        .accessibilityElement(children: .combine)
    }

    private var focusField: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(SummaryCopy.focusOptionalLabel)
                .font(.sfFootnote.weight(.semibold))
                .foregroundStyle(ColorTokens.textSecondary)

            TextField(
                "",
                text: $viewModel.focusTopics,
                prompt: Text(L10n.summaryFocusPlaceholder.string).foregroundStyle(ColorTokens.textTertiary)
            )
            .font(.sfCallout)
            .foregroundStyle(ColorTokens.textPrimary)
            .focused($isFocusFieldActive)
            .submitLabel(.done)
            .onSubmit { isFocusFieldActive = false }
            .onChange(of: viewModel.focusTopics) {
                viewModel.limitFocusTopics()
            }
            .padding(.horizontal, Spacing.s4)
            .frame(minHeight: 52)
            .overlay(
                RoundedRectangle(cornerRadius: Radius.m, style: .continuous)
                    .strokeBorder(viewModel.focusError == nil ? ColorTokens.outline : ColorTokens.error, lineWidth: 1)
            )
            .accessibilityLabel(L10n.summaryFocusLabel.string)

            HStack(alignment: .top) {
                if let focusError = viewModel.focusError {
                    Label(focusError, systemImage: "exclamationmark.circle.fill")
                        .foregroundStyle(ColorTokens.error)
                } else {
                    Text(SummaryCopy.focusHint)
                        .foregroundStyle(ColorTokens.textSecondary)
                }
                Spacer()
                Text(verbatim: "\(viewModel.focusTopics.count)/\(SummaryLimits.focusMaxCharacters)")
                    .foregroundStyle(ColorTokens.textSecondary)
                    .monospacedDigit()
            }
            .font(.sfFootnote)
        }
    }
}
