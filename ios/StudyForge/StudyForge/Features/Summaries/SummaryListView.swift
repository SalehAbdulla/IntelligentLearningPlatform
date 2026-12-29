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
        .background(ColorTokens.surface)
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
        List(viewModel.summaries) { summary in
            Button {
                opened = summary
            } label: {
                row(summary)
            }
            .buttonStyle(.plain)
            .listRowBackground(Color.clear)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
            .accessibilityHint(SummaryCopy.savedOpenHint)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .refreshable { await viewModel.load() }
    }

    private func row(_ summary: Summary) -> some View {
        HStack(spacing: Spacing.s3) {
            VStack(alignment: .leading, spacing: Spacing.s1) {
                Text(summary.title)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .lineLimit(2)
                Text(summary.tldr)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .lineLimit(2)
                Text(SummaryCopy.savedRow(
                    settings: summary.settingsLine,
                    date: summary.createdAt.formatted(date: .abbreviated, time: .omitted)
                ))
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textSecondary)
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)

            Image(systemName: "chevron.forward")
                .font(.sfCaption.weight(.semibold))
                .foregroundStyle(ColorTokens.textTertiary)
                .accessibilityHidden(true)
        }
        .padding(.vertical, Spacing.s2)
        .frame(minHeight: Layout.minTouchTarget)
        .contentShape(Rectangle())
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
