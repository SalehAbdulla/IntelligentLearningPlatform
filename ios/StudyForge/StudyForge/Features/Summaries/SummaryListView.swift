import SwiftUI

/// Home → Summaries: every saved summary, newest first. Tapping one opens it to read.
struct SummaryListView<Library: View>: View {

    private let store: any SummaryStore
    private let router: AIRouter
    private let library: () -> Library

    @State private var viewModel: SummaryListViewModel
    @State private var opened: Summary?

    init(
        store: any SummaryStore,
        materials: any MaterialStore,
        router: AIRouter,
        @ViewBuilder library: @escaping () -> Library
    ) {
        self.store = store
        self.router = router
        self.library = library
        _viewModel = State(initialValue: SummaryListViewModel(store: store, materials: materials))
    }

    var body: some View {
        Group {
            if viewModel.isLoading {
                ProgressView()
            } else if let error = viewModel.error {
                SFErrorBanner(error: error, onRecover: { Task { await viewModel.load() } })
                    .padding(Layout.screenMargin)
            } else if viewModel.summaries.isEmpty {
                emptyState
            } else {
                list
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(SummaryBackdrop())
        .navigationTitle(SummaryCopy.listTitle)
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.load() }
        .sheet(item: $opened, onDismiss: { Task { await viewModel.load() } }) { summary in
            SummaryScreensView(
                material: viewModel.material(for: summary),
                router: router,
                store: store,
                opening: summary
            )
        }
    }

    private var list: some View {
        List(viewModel.visibleSummaries) { summary in
            Button {
                opened = summary
            } label: {
                SummaryListCard(summary: summary)
            }
            .buttonStyle(SummaryCardButtonStyle())
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
            .listRowInsets(EdgeInsets(
                top: Spacing.s2,
                leading: Layout.screenMargin,
                bottom: Spacing.s2,
                trailing: Layout.screenMargin
            ))
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
            .accessibilityHint(SummaryCopy.savedOpenHint)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .scrollDismissesKeyboard(.immediately)
        .overlay {
            if viewModel.visibleSummaries.isEmpty {
                ContentUnavailableView.search(text: viewModel.query)
            }
        }
        .safeAreaInset(edge: .top, spacing: 0) { searchField }
        .refreshable { await viewModel.load() }
    }

    /// Our own field rather than `.searchable`: the system places that at the bottom of the screen,
    /// under the app's floating tab bar.
    private var searchField: some View {
        HStack(spacing: Spacing.s2) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(ColorTokens.textSecondary)
                .accessibilityHidden(true)
            TextField(
                "",
                text: $viewModel.query,
                prompt: Text(SummaryCopy.listSearchPrompt).foregroundStyle(ColorTokens.textSecondary)
            )
            .foregroundStyle(ColorTokens.textPrimary)
            .autocorrectionDisabled()
            .submitLabel(.search)
            .accessibilityLabel(SummaryCopy.listSearchPrompt)
            .accessibilityAddTraits(.isSearchField)

            if !viewModel.query.isEmpty {
                Button {
                    viewModel.query = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(ColorTokens.textSecondary)
                        .frame(minWidth: Layout.minTouchTarget, minHeight: Layout.minTouchTarget)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(SummaryCopy.listClearSearch)
            }
        }
        .font(.sfCallout)
        .padding(.leading, Spacing.s3)
        .padding(.trailing, viewModel.query.isEmpty ? Spacing.s3 : 0)
        .frame(minHeight: Layout.minTouchTarget)
        .background(.regularMaterial, in: .rect(cornerRadius: Radius.m))
        .overlay(
            RoundedRectangle(cornerRadius: Radius.m, style: .continuous)
                .strokeBorder(ColorTokens.outline, lineWidth: 1)
        )
        .padding(.horizontal, Layout.screenMargin)
        .padding(.vertical, Spacing.s2)
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label(SummaryCopy.listEmptyTitle, systemImage: "doc.text")
        } description: {
            Text(SummaryCopy.listEmptyBody)
        } actions: {
            NavigationLink(SummaryCopy.listOpenLibrary, destination: library)
                .buttonStyle(.borderedProminent)
                .tint(ColorTokens.primary)
        }
    }
}

/// One saved summary: what it is, a taste of it, and how it was made.
private struct SummaryListCard: View {

    let summary: Summary

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .body) private var iconSize: CGFloat = 40

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            HStack(alignment: .center, spacing: Spacing.s3) {
                Image(systemName: summary.style.symbolName)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.onPrimaryContainer)
                    .frame(width: iconSize, height: iconSize)
                    .background(ColorTokens.primaryContainer, in: .rect(cornerRadius: Radius.s))
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 2) {
                    Text(summary.title)
                        .font(.sfBodyEmph)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)
                    Text(summary.createdAt, format: .dateTime.day().month(.abbreviated).year())
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Image(systemName: "chevron.forward")
                    .font(.sfCaption.weight(.semibold))
                    .foregroundStyle(ColorTokens.textTertiary)
                    .accessibilityHidden(true)
            }

            Text(summary.tldr)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .lineLimit(3)

            SFChipFlow(spacing: Spacing.s2, lineSpacing: Spacing.s2) {
                tag(summary.length.optionTitle)
                tag(summary.style.optionTitle)
                tag(SummaryCopy.listPoints(summary.keyPoints.count))
            }
        }
        .multilineTextAlignment(.leading)
        .padding(Spacing.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .summaryGlass(cornerRadius: Radius.l, strong: true)
        .compositingGroup()
        .shadow(color: .black.opacity(0.05), radius: 8, y: 3)
        .contentShape(.rect(cornerRadius: Radius.l))
    }

    private func tag(_ title: String) -> some View {
        Text(title)
            .font(.sfCaption.weight(.semibold))
            .foregroundStyle(ColorTokens.onPrimaryContainer)
            .padding(.horizontal, Spacing.s2)
            .padding(.vertical, Spacing.s1)
            .background(ColorTokens.primaryContainer.opacity(0.7), in: .capsule)
    }
}

private struct SummaryCardButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(configuration.isPressed ? 0.6 : 1)
    }
}

private extension SummaryStyle {
    var symbolName: String {
        switch self {
        case .bullets: "list.bullet"
        case .narrative: "text.alignleft"
        case .cornell: "rectangle.split.2x1"
        }
    }
}
