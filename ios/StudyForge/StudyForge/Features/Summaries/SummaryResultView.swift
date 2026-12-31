import SwiftUI

struct SummaryResultView: View {

    let viewModel: SummaryScreensViewModel
    let summary: GeneratedSummary
    let router: AIRouter
    let learningStyle: LearningStyle

    @Environment(AppContainer.self) private var container: AppContainer?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var isShowingSource = false
    @State private var opensViewerAfterSource = false
    @State private var isShowingViewer = false
    @State private var isEditing = false
    @State private var isConfirmingDiscard = false
    @State private var isMakingCards = false
    @State private var isShowingCardsUnavailable = false
    @State private var isPickingFolder = false
    @State private var isShowingFolderUnavailable = false
    @State private var isConfirmingDelete = false
    @State private var pendingRegeneration: SummaryRegeneration?
    @State private var addedFolderName: String?
    @State private var isRecreating = false
    @State private var pendingKeptPoints: Set<Int>?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s5) {
                Button {
                    if viewModel.isSaved {
                        viewModel.backToConfigure()
                    } else {
                        isConfirmingDiscard = true
                    }
                } label: {
                    Label(L10n.commonBack.string, systemImage: "chevron.backward")
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.primary)
                        .frame(minHeight: Layout.minTouchTarget)
                }

                HStack(alignment: .top, spacing: Spacing.s3) {
                    Text(summary.title)
                        .font(.sfTitleM)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityAddTraits(.isHeader)

                    Button {
                        isShowingSource = true
                    } label: {
                        Label(summary.source.chipTitle, systemImage: "doc.text.fill")
                            .font(.sfCaption.weight(.semibold))
                            .foregroundStyle(SummaryInk.onSuccess)
                            .padding(.horizontal, Spacing.s3)
                            .frame(minWidth: 100, minHeight: 26)
                            .background(ColorTokens.success, in: .capsule)
                            .frame(minHeight: Layout.minTouchTarget, alignment: .top)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(SummaryCopy.sourceAccessibility(label: L10n.summarySource.string, page: summary.source.pageLabel))
                }

                VStack(alignment: .leading, spacing: Spacing.s1) {
                    Text(summary.settingsLine)
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textSecondary)

                    if summary.showsAIDraftLabel {
                        Label(SummaryCopy.aiDrafted, systemImage: "sparkles")
                            .font(.sfCaption.weight(.semibold))
                            .foregroundStyle(ColorTokens.textSecondary)
                    }
                }
                .padding(.top, -Spacing.s3)

                tldrCard

                keyPointsHeader
                keyPoints

                if !summary.glossary.isEmpty {
                    sectionTitle(L10n.summaryGlossaryHeading.string)
                    ForEach(summary.glossary) { item in
                        glossaryCard(item)
                    }
                }

                if let error = viewModel.error {
                    SFErrorBanner(error: error, onRecover: recoverAction, recoverTitle: recoverTitle)
                }

                actions
                    .padding(.top, Spacing.s2)

                if viewModel.isSaved {
                    HStack(spacing: Spacing.s3) {
                        Label(L10n.summarySavedTitle.string, systemImage: "checkmark.circle.fill")
                            .font(.sfFootnote.weight(.semibold))
                            .foregroundStyle(ColorTokens.successText)
                        Spacer(minLength: 0)
                        Button {
                            if container != nil {
                                isPickingFolder = true
                            } else {
                                isShowingFolderUnavailable = true
                            }
                        } label: {
                            Label(SummaryCopy.addToFolder, systemImage: "folder.badge.plus")
                                .font(.sfFootnote.weight(.semibold))
                                .foregroundStyle(ColorTokens.primary)
                                .frame(minHeight: Layout.minTouchTarget)
                        }
                    }
                    .transition(.opacity)

                    if let addedFolderName {
                        Label(SummaryCopy.folderAdded(addedFolderName), systemImage: "folder.fill")
                            .font(.sfFootnote.weight(.semibold))
                            .foregroundStyle(ColorTokens.successText)
                            .padding(.top, -Spacing.s3)
                    }
                } else if viewModel.hasUnsavedChanges {
                    Label(SummaryCopy.edited, systemImage: "pencil.circle.fill")
                        .font(.sfFootnote.weight(.semibold))
                        .foregroundStyle(ColorTokens.warningText)
                }

                Text(SummaryCopy.disclaimer)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                Button(role: .destructive) {
                    isConfirmingDelete = true
                } label: {
                    if viewModel.isDeleting {
                        ProgressView()
                            .tint(ColorTokens.error)
                    } else {
                        Text(SummaryCopy.deleteAction)
                    }
                }
                .buttonStyle(SummaryDestructiveButtonStyle())
                .disabled(viewModel.isDeleting || viewModel.isSaving)
                .accessibilityLabel(SummaryCopy.deleteAction)
            }
            .padding(.horizontal, Layout.screenMargin + Spacing.s3)
            .padding(.bottom, Spacing.s6)
        }
        .sensoryFeedback(.success, trigger: viewModel.isSaved) { _, saved in saved }
        .sheet(isPresented: $isShowingSource, onDismiss: {
            if opensViewerAfterSource {
                opensViewerAfterSource = false
                isShowingViewer = true
            }
        }) {
            SummarySourceSheet(source: summary.source) {
                opensViewerAfterSource = true
                isShowingSource = false
            }
        }
        .sheet(isPresented: $isShowingViewer) {
            SummaryMaterialViewer(material: viewModel.material, source: summary.source)
        }
        .sheet(isPresented: $isEditing, onDismiss: {
            if let scope = pendingRegeneration {
                pendingRegeneration = nil
                viewModel.regenerate(scope)
            }
        }) {
            SummaryEditSheet(viewModel: viewModel, summary: summary) { scope in
                pendingRegeneration = scope
            }
        }
        .sheet(isPresented: $isRecreating, onDismiss: {
            if let kept = pendingKeptPoints {
                pendingKeptPoints = nil
                viewModel.recreate(keeping: kept)
            }
        }) {
            SummaryRecreateSheet(
                keyPoints: summary.keyPoints,
                allowance: viewModel.showsCloudAllowance
                    ? SummaryCopy.allowance(remaining: viewModel.remainingThisMonth, limit: viewModel.monthlyLimit)
                    : nil
            ) { kept in
                pendingKeptPoints = kept
            }
        }
        .sheet(isPresented: $isMakingCards) {
            if let container {
                FlashcardGenerateView(
                    initialMaterial: viewModel.material,
                    materialStore: container.materials,
                    deckStore: container.decks,
                    router: router,
                    learningStyle: learningStyle
                )
            }
        }
        .sheet(isPresented: $isPickingFolder) {
            if let container, let id = viewModel.savedSummaryID {
                SummaryFolderSheet(
                    summaryID: id,
                    summaryTitle: summary.title,
                    store: container.folders,
                    userName: container.session?.displayName ?? ""
                ) { folderName in
                    addedFolderName = folderName
                }
            }
        }
        .confirmationDialog(SummaryCopy.deleteTitle, isPresented: $isConfirmingDelete, titleVisibility: .visible) {
            Button(SummaryCopy.deleteConfirm, role: .destructive) {
                Task {
                    if await viewModel.deleteSummary() {
                        AccessibilityNotification.Announcement(SummaryCopy.deletedAnnouncement).post()
                    }
                }
            }
            Button(L10n.commonCancel.string, role: .cancel) {}
        } message: {
            Text(viewModel.savedSummaryID == nil ? SummaryCopy.deleteMessageUnsaved : SummaryCopy.deleteMessageSaved)
        }
        .confirmationDialog(SummaryCopy.discardTitle, isPresented: $isConfirmingDiscard, titleVisibility: .visible) {
            Button(SummaryCopy.discardConfirm, role: .destructive) {
                viewModel.backToConfigure()
            }
            Button(L10n.commonCancel.string, role: .cancel) {}
        } message: {
            Text(SummaryCopy.discardMessage)
        }
        .alert(SummaryCopy.folderTitle, isPresented: $isShowingFolderUnavailable) {
            Button(L10n.commonDone.string, role: .cancel) {}
        } message: {
            Text(SummaryCopy.folderUnavailable)
        }
        .alert(SummaryCopy.cardsTitle, isPresented: $isShowingCardsUnavailable) {
            Button(L10n.commonDone.string, role: .cancel) {}
        } message: {
            Text(SummaryCopy.cardsUnavailable)
        }
    }

    private var tldrCard: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(SummaryCopy.tldr)
                .font(.sfFootnote.weight(.semibold))
            Text(summary.tldr)
                .font(.sfCallout)
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(ColorTokens.onPrimaryContainer)
        .padding(Spacing.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ColorTokens.primaryContainer, in: .rect(cornerRadius: 14))
        .accessibilityElement(children: .combine)
    }

    private var keyPointsHeader: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s1))
            : AnyLayout(HStackLayout(spacing: Spacing.s3))
        return layout {
            sectionTitle(L10n.summaryKeyPointsHeading.string)
                .frame(maxWidth: .infinity, alignment: .leading)

            // With a single point there is nothing that may be removed, so there is nothing to offer.
            if summary.keyPoints.count > 1 {
                Button {
                    isRecreating = true
                } label: {
                    Label(SummaryCopy.recreate, systemImage: "arrow.clockwise")
                        .font(.sfFootnote.weight(.semibold))
                        .foregroundStyle(ColorTokens.primary)
                        .frame(minHeight: Layout.minTouchTarget)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(viewModel.isSaving || viewModel.isDeleting || viewModel.materialError != nil)
                .accessibilityHint(SummaryCopy.recreateHint)
            }
        }
    }

    @ViewBuilder
    private var keyPoints: some View {
        switch summary.style {
        case .bullets:
            VStack(spacing: Spacing.s2) {
                ForEach(Array(summary.keyPoints.enumerated()), id: \.offset) { _, point in
                    HStack(alignment: .firstTextBaseline, spacing: Spacing.s3) {
                        Circle()
                            .fill(ColorTokens.primary)
                            .frame(width: 7, height: 7)
                            .accessibilityHidden(true)
                        Text(point)
                            .font(.sfCallout)
                            .foregroundStyle(ColorTokens.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, Spacing.s3)
                    .padding(.vertical, Spacing.s2)
                    .frame(minHeight: 36)
                    .summaryGlass(cornerRadius: 10)
                }
            }
        case .narrative:
            Text(summary.keyPoints.map { $0.hasSuffix(".") ? $0 : $0 + "." }.joined(separator: " "))
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(Spacing.s4)
                .frame(maxWidth: .infinity, alignment: .leading)
                .summaryGlass(strong: true)
        case .cornell:
            VStack(spacing: 0) {
                ForEach(Array(summary.keyPoints.enumerated()), id: \.offset) { index, point in
                    HStack(alignment: .top, spacing: Spacing.s3) {
                        Text(verbatim: "Q\(index + 1)")
                            .font(.sfFootnote.weight(.semibold))
                            .foregroundStyle(ColorTokens.primary)
                            .frame(width: Spacing.s8, alignment: .leading)
                        Text(point)
                            .font(.sfCallout)
                            .foregroundStyle(ColorTokens.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                    }
                    .padding(Spacing.s3)
                    if index < summary.keyPoints.count - 1 {
                        Divider()
                    }
                }
            }
            .summaryGlass(strong: true)
        }
    }

    private func glossaryCard(_ item: SummaryGlossaryItem) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s1) {
            Text(item.term)
                .font(.sfFootnote.weight(.semibold))
                .foregroundStyle(ColorTokens.textPrimary)
            Text(item.definition)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Text(item.confidenceLabel)
                .font(.sfCaption)
                .foregroundStyle(item.isHighConfidence ? ColorTokens.successText : ColorTokens.warningText)
                .padding(.top, Spacing.s1)
        }
        .padding(Spacing.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .summaryGlass(strong: true)
        .accessibilityElement(children: .combine)
    }

    private var actions: some View {
        VStack(spacing: Spacing.s2) {
            HStack(spacing: Spacing.s2) {
                Button {
                    Task {
                        await viewModel.save()
                        if viewModel.isSaved {
                            AccessibilityNotification.Announcement(SummaryCopy.savedAnnouncement).post()
                        }
                    }
                } label: {
                    if viewModel.isSaving {
                        ProgressView()
                            .tint(SummaryInk.onSuccess)
                    } else {
                        Label(
                            viewModel.isSaved ? SummaryCopy.saved : SummaryCopy.save,
                            systemImage: viewModel.isSaved ? "checkmark" : "square.and.arrow.down"
                        )
                    }
                }
                .buttonStyle(SummarySaveButtonStyle())
                .disabled(viewModel.isSaved || viewModel.isSaving || viewModel.isDeleting)
                .accessibilityLabel(viewModel.isSaving ? L10n.summarySaving.string : (viewModel.isSaved ? SummaryCopy.saved : SummaryCopy.save))

                Button { isEditing = true } label: {
                    Image(systemName: "pencil")
                }
                .buttonStyle(SummaryIconButtonStyle())
                .disabled(viewModel.isSaving || viewModel.isDeleting)
                .accessibilityLabel(SummaryCopy.edit)

                ShareLink(item: summary.shareText, subject: Text(summary.title)) {
                    Image(systemName: "square.and.arrow.up")
                }
                .buttonStyle(SummaryIconButtonStyle())
                .accessibilityLabel(SummaryCopy.share)
            }

            Button(SummaryCopy.makeCards) {
                if container != nil {
                    isMakingCards = true
                } else {
                    isShowingCardsUnavailable = true
                }
            }
            .buttonStyle(SummaryPrimaryButtonStyle())
            .disabled(viewModel.isDeleting || viewModel.materialError != nil)
            .accessibilityLabel(L10n.libraryMakeCards.string)
        }
    }

    private var recoverAction: (() -> Void)? {
        switch viewModel.resultFailure {
        case .some(.save):
            return { Task { await viewModel.save() } }
        case .some(.delete):
            return { Task { await viewModel.deleteSummary() } }
        case .some(.regenerate), nil:
            return { viewModel.dismissError() }
        }
    }

    private var recoverTitle: String? {
        switch viewModel.resultFailure {
        case .some(.save), .some(.delete):
            return nil
        case .some(.regenerate), nil:
            return L10n.commonDone.string
        }
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.sfSubhead)
            .foregroundStyle(ColorTokens.textPrimary)
            .padding(.top, Spacing.s1)
            .accessibilityAddTraits(.isHeader)
    }
}

struct SummarySaveButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.sfBodyEmph)
            .foregroundStyle(SummaryInk.onSuccess)
            .padding(.horizontal, Spacing.s4)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(ColorTokens.success, in: .rect(cornerRadius: Radius.m))
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.7 : (isEnabled ? 1 : 0.5))
    }
}

struct SummaryIconButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.sfBodyEmph)
            .foregroundStyle(ColorTokens.primary)
            .frame(minWidth: 52, minHeight: 52)
            .summaryGlass(strong: true)
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.6 : (isEnabled ? 1 : 0.5))
    }
}

struct SummaryActionButtonStyle: ButtonStyle {
    var isPrimary = false

    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.sfFootnote.weight(.semibold))
            .lineLimit(2)
            .multilineTextAlignment(.center)
            .minimumScaleFactor(0.8)
            .foregroundStyle(isPrimary ? SummaryInk.onPrimary : ColorTokens.textPrimary)
            .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget)
            .background {
                if isPrimary {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(ColorTokens.primary)
                } else {
                    Color.clear.summaryGlass(cornerRadius: 10)
                }
            }
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.6 : (isEnabled ? 1 : 0.5))
    }
}
