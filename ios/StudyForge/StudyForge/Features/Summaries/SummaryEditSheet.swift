import SwiftUI

struct SummaryEditablePoint: Identifiable, Equatable {
    let id = UUID()
    var text: String
}

struct SummaryEditSheet: View {

    let viewModel: SummaryScreensViewModel
    let summary: GeneratedSummary
    let onRegenerate: (SummaryRegeneration) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var title: String
    @State private var tldr: String
    @State private var points: [SummaryEditablePoint]
    @State private var showsAIDraftLabel: Bool
    @State private var isConfirmingDiscard = false
    @State private var confirmingRegeneration: SummaryRegeneration?

    init(
        viewModel: SummaryScreensViewModel,
        summary: GeneratedSummary,
        onRegenerate: @escaping (SummaryRegeneration) -> Void = { _ in }
    ) {
        self.viewModel = viewModel
        self.summary = summary
        self.onRegenerate = onRegenerate
        _title = State(initialValue: summary.title)
        _tldr = State(initialValue: summary.tldr)
        _points = State(initialValue: summary.keyPoints.map { SummaryEditablePoint(text: $0) })
        _showsAIDraftLabel = State(initialValue: summary.showsAIDraftLabel)
    }

    private var error: String? {
        viewModel.editError(title: title, tldr: tldr, keyPoints: points.map(\.text))
    }

    private var hasChanges: Bool {
        title != summary.title
            || tldr != summary.tldr
            || points.map(\.text) != summary.keyPoints
            || showsAIDraftLabel != summary.showsAIDraftLabel
    }

    private var isConfirmingRegeneration: Binding<Bool> {
        Binding(
            get: { confirmingRegeneration != nil },
            set: { isPresented in
                if !isPresented {
                    confirmingRegeneration = nil
                }
            }
        )
    }

    private var regenerationTitle: String {
        confirmingRegeneration == .keyPoints ? SummaryCopy.regeneratePartTitle : SummaryCopy.regenerateTitle
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(SummaryCopy.titleField, text: $title)
                        .onChange(of: title) {
                            if title.count > SummaryLimits.titleMaxCharacters {
                                title = String(title.prefix(SummaryLimits.titleMaxCharacters))
                            }
                        }
                } header: {
                    Text(SummaryCopy.titleField)
                }

                Section {
                    TextField(SummaryCopy.tldr, text: $tldr, axis: .vertical)
                        .lineLimit(3...6)
                        .onChange(of: tldr) {
                            if tldr.count > SummaryLimits.tldrMaxCharacters {
                                tldr = String(tldr.prefix(SummaryLimits.tldrMaxCharacters))
                            }
                        }
                } header: {
                    Text(SummaryCopy.tldr)
                } footer: {
                    Text(verbatim: "\(tldr.count)/\(SummaryLimits.tldrMaxCharacters)")
                        .monospacedDigit()
                }

                Section {
                    ForEach($points) { $point in
                        HStack {
                            TextField(L10n.summaryKeyPointsHeading.string, text: $point.text, axis: .vertical)
                                .onChange(of: point.text) {
                                    if point.text.count > SummaryLimits.keyPointMaxCharacters {
                                        point.text = String(point.text.prefix(SummaryLimits.keyPointMaxCharacters))
                                    }
                                }
                            Button {
                                points.removeAll { $0.id == point.id }
                            } label: {
                                Image(systemName: "minus.circle.fill")
                                    .foregroundStyle(ColorTokens.error)
                                    .frame(minWidth: Layout.minTouchTarget, minHeight: Layout.minTouchTarget)
                            }
                            .buttonStyle(.plain)
                            .disabled(points.count <= 1)
                            .accessibilityLabel(L10n.commonDelete.string)
                        }
                    }

                    if points.count < SummaryLimits.keyPointMaxCount {
                        Button {
                            points.append(SummaryEditablePoint(text: ""))
                        } label: {
                            Label(SummaryCopy.addKeyPoint, systemImage: "plus.circle.fill")
                        }
                    }
                } header: {
                    Text(L10n.summaryKeyPointsHeading.string)
                } footer: {
                    Text(SummaryCopy.pointsFooter(count: SummaryLimits.keyPointMaxCount, characters: SummaryLimits.keyPointMaxCharacters))
                }

                Section {
                    Toggle(isOn: $showsAIDraftLabel) {
                        Label(SummaryCopy.watermarkToggle, systemImage: "sparkles")
                    }
                    .tint(ColorTokens.success)
                } footer: {
                    Text(SummaryCopy.watermarkFooter(citation: summary.source.pageLabel))
                }

                Section {
                    regenerateButtons
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                } footer: {
                    Text(SummaryCopy.regenerateFooter)
                }

                if let error {
                    Section {
                        Label(error, systemImage: "exclamationmark.circle.fill")
                            .foregroundStyle(ColorTokens.error)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(SummaryBackdrop())
            .navigationTitle(SummaryCopy.editSheetTitle)
            .navigationBarTitleDisplayMode(.inline)
            .safeAreaInset(edge: .bottom) {
                bottomActions
            }
            .confirmationDialog(SummaryCopy.discardChangesTitle, isPresented: $isConfirmingDiscard, titleVisibility: .visible) {
                Button(SummaryCopy.discardConfirm, role: .destructive) { dismiss() }
                Button(SummaryCopy.keepEditing, role: .cancel) {}
            }
            .confirmationDialog(
                regenerationTitle,
                isPresented: isConfirmingRegeneration,
                titleVisibility: .visible,
                presenting: confirmingRegeneration
            ) { scope in
                Button(SummaryCopy.regenerateConfirm) {
                    regenerate(scope)
                }
                Button(L10n.commonCancel.string, role: .cancel) {}
            } message: { scope in
                Text(scope == .all ? SummaryCopy.regenerateMessage : SummaryCopy.regeneratePartMessage)
            }
        }
        .interactiveDismissDisabled(hasChanges)
    }

    private var regenerateButtons: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: Spacing.s2))
            : AnyLayout(HStackLayout(spacing: Spacing.s2))
        return layout {
            Button(SummaryCopy.regeneratePart) {
                confirmingRegeneration = .keyPoints
            }
            .buttonStyle(SummaryActionButtonStyle())

            Button(SummaryCopy.regenerateAll) {
                confirmingRegeneration = .all
            }
            .buttonStyle(SummaryActionButtonStyle())
        }
        .disabled(viewModel.materialError != nil)
    }

    private var bottomActions: some View {
        VStack(spacing: Spacing.s2) {
            Button(SummaryCopy.saveChanges) {
                viewModel.applyEdits(
                    title: title,
                    tldr: tldr,
                    keyPoints: points.map(\.text),
                    showsAIDraftLabel: showsAIDraftLabel
                )
                dismiss()
            }
            .buttonStyle(SummaryPrimaryButtonStyle())
            .disabled(error != nil || !hasChanges)

            Button(SummaryCopy.discardConfirm, role: .destructive) {
                if hasChanges {
                    isConfirmingDiscard = true
                } else {
                    dismiss()
                }
            }
            .buttonStyle(SummaryDestructiveButtonStyle())
        }
        .padding(.horizontal, Layout.screenMargin + Spacing.s3)
        .padding(.vertical, Spacing.s3)
        .background(.bar)
    }

    private func regenerate(_ scope: SummaryRegeneration) {
        if scope == .keyPoints, hasChanges, error == nil {
            viewModel.applyEdits(
                title: title,
                tldr: tldr,
                keyPoints: points.map(\.text),
                showsAIDraftLabel: showsAIDraftLabel
            )
        }
        onRegenerate(scope)
        dismiss()
    }
}
