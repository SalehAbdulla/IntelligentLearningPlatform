import SwiftUI

struct CompanionHomeView: View {

    let container: AppContainer

    @State private var model: CompanionHomeModel
    @State private var activeChat: CompanionChatRoute?
    @State private var isPickingScope = false
    @State private var openNote: CompanionNote?
    @State private var isShowingEngineOptions = false
    @FocusState private var isAskFocused: Bool
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    init(container: AppContainer) {
        self.container = container
        let engine = CompanionEngine(
            index: CompanionIndex.shared,
            router: container.ai,
            materials: container.materials,
            preferences: UserDefaultsCompanionPreferences()
        )
        let quizzes = container.quizzes
        let decks = container.decks
        _model = State(initialValue: CompanionHomeModel(
            engine: engine,
            store: container.coach,
            notes: FileCompanionNoteStore.shared,
            mastery: {
                await CompanionMastery.load(quizzes: quizzes, decks: decks)
            }
        ))
    }

    var body: some View {
        ZStack {
            SummaryBackdrop()
            if model.hasLoaded && model.needsFallbackChoice {
                CompanionFallbackView { choice in
                    model.choose(choice)
                }
            } else {
                VStack(spacing: 0) {
                    ScrollView {
                        VStack(alignment: .leading, spacing: Spacing.s5) {
                            header
                            content
                        }
                        .padding(.horizontal, CompanionLayout.margin)
                        .padding(.bottom, Spacing.s6)
                        .frame(maxWidth: Layout.maxContentWidth)
                        .frame(maxWidth: .infinity)
                    }
                    .refreshable { await model.load() }
                    .scrollDismissesKeyboard(.interactively)

                    askBar
                }
            }
        }
        .navigationTitle(CompanionCopy.homeTitle)
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Picker(CompanionCopy.engineMenu, selection: Binding(get: { model.engineChoice }, set: { model.choose($0) })) {
                        ForEach(CompanionEngineChoice.allCases) { choice in
                            Text(CompanionCopy.engineChoiceTitle(choice)).tag(choice)
                        }
                    }
                } label: {
                    Label(CompanionCopy.engineMenu, systemImage: "cpu")
                }
            }
        }
        .task { await model.load() }
        .navigationDestination(item: $activeChat) { route in
            CompanionChatView(container: container, engine: model.engine, thread: route.thread, firstQuestion: route.question)
                .onDisappear { Task { await model.load() } }
        }
        .sheet(isPresented: $isPickingScope) {
            scopeSheet
        }
        .sheet(item: $openNote) { note in
            noteSheet(note)
        }
        .sheet(isPresented: $isShowingEngineOptions) {
            NavigationStack {
                ZStack {
                    SummaryBackdrop()
                    CompanionFallbackView { choice in
                        model.choose(choice)
                        isShowingEngineOptions = false
                    }
                }
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(L10n.commonCancel.string) { isShowingEngineOptions = false }
                    }
                }
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(CompanionCopy.homeSubtitle)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textSecondary)
            Button {
                isPickingScope = true
            } label: {
                Label(model.scopeLabel, systemImage: "magnifyingglass")
                    .font(.sfFootnote.weight(.semibold))
                    .foregroundStyle(ColorTokens.onPrimaryContainer)
                    .padding(.horizontal, Spacing.s3)
                    .frame(minHeight: 30)
                    .background(ColorTokens.primaryContainer, in: .capsule)
                    .frame(minHeight: Layout.minTouchTarget)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(!model.hasLibrary)
            .accessibilityHint(CompanionCopy.scopeHint)
            if model.answersOffline {
                Label(CompanionCopy.offlineBanner, systemImage: "wifi.slash")
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.warningText)
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if !model.hasLoaded {
            ProgressView()
                .frame(maxWidth: .infinity)
                .padding(.top, Spacing.s10)
        } else if !model.hasLibrary {
            Label(CompanionCopy.emptyLibrary, systemImage: "books.vertical")
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .padding(Spacing.s4)
                .frame(maxWidth: .infinity, alignment: .leading)
                .summaryGlass(strong: true)
        } else {
            if let error = model.error {
                SFErrorBanner(error: error, onRecover: { Task { await model.load() } })
            }
            suggestions
            tools
            recentThreads
            savedNotes
        }
    }

    private var suggestions: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(CompanionCopy.tryAsking)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textPrimary)
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: Spacing.s2) {
                ForEach(model.suggestions, id: \.self) { suggestion in
                    Button {
                        open(question: suggestion)
                    } label: {
                        HStack(spacing: Spacing.s3) {
                            Text(suggestion)
                                .font(.sfCallout.weight(.semibold))
                                .foregroundStyle(ColorTokens.textPrimary)
                                .multilineTextAlignment(.leading)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            Image(systemName: "chevron.forward")
                                .font(.sfFootnote.weight(.semibold))
                                .foregroundStyle(ColorTokens.textSecondary)
                                .accessibilityHidden(true)
                        }
                        .padding(.horizontal, Spacing.s4)
                        .padding(.vertical, Spacing.s3)
                        .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget + Spacing.s2)
                        .summaryGlass(strong: true)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var tools: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: Spacing.s2))
            : AnyLayout(HStackLayout(spacing: Spacing.s2))
        return layout {
            NavigationLink {
                CompanionPathView(container: container)
            } label: {
                toolCard(
                    title: CompanionCopy.pathTitle,
                    detail: model.weakTopicCount > 0 ? CompanionCopy.weakTopics(model.weakTopicCount) : CompanionCopy.pathSubtitle,
                    symbol: "point.topleft.down.to.point.bottomright.curvepath"
                )
            }
            .buttonStyle(.plain)
            NavigationLink {
                CompanionVoiceQuizView(container: container)
            } label: {
                toolCard(title: CompanionCopy.voiceTitle, detail: CompanionCopy.voiceSubtitle, symbol: "waveform")
            }
            .buttonStyle(.plain)
        }
    }

    private func toolCard(title: String, detail: String, symbol: String) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s1) {
            Image(systemName: symbol)
                .font(.sfBody)
                .foregroundStyle(ColorTokens.primary)
                .accessibilityHidden(true)
            Text(title)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textPrimary)
            Text(detail)
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textSecondary)
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)
        }
        .padding(Spacing.s3)
        .frame(maxWidth: .infinity, minHeight: 96, alignment: .topLeading)
        .summaryGlass(strong: true)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var recentThreads: some View {
        if !model.threads.isEmpty {
            VStack(alignment: .leading, spacing: Spacing.s2) {
                CompanionSectionHeader(title: CompanionCopy.recentTitle)
                ForEach(model.threads.prefix(5)) { thread in
                    Button {
                        activeChat = CompanionChatRoute(thread: thread, question: nil)
                    } label: {
                        HStack(spacing: Spacing.s3) {
                            Image(systemName: "bubble.left.and.text.bubble.right")
                                .foregroundStyle(ColorTokens.primary)
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(thread.title.isEmpty ? CompanionCopy.homeTitle : thread.title)
                                    .font(.sfCallout)
                                    .foregroundStyle(ColorTokens.textPrimary)
                                    .lineLimit(1)
                                Text(thread.updatedAt.formatted(.relative(presentation: .named)))
                                    .font(.sfCaption)
                                    .foregroundStyle(ColorTokens.textSecondary)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(Spacing.s3)
                        .frame(minHeight: Layout.minTouchTarget + Spacing.s2)
                        .summaryGlass()
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        Button(role: .destructive) {
                            Task { await model.delete(thread) }
                        } label: {
                            Label(CompanionCopy.delete, systemImage: "trash")
                        }
                    }
                    .accessibilityAction(named: CompanionCopy.delete) {
                        Task { await model.delete(thread) }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var savedNotes: some View {
        if !model.notes.isEmpty {
            VStack(alignment: .leading, spacing: Spacing.s2) {
                CompanionSectionHeader(title: CompanionCopy.savedTitle)
                ForEach(model.notes.prefix(5)) { note in
                    Button {
                        openNote = note
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(note.question)
                                .font(.sfCallout)
                                .foregroundStyle(ColorTokens.textPrimary)
                                .lineLimit(1)
                            Text(note.answer)
                                .font(.sfCaption)
                                .foregroundStyle(ColorTokens.textSecondary)
                                .lineLimit(2)
                        }
                        .padding(Spacing.s3)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .summaryGlass()
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        Button(role: .destructive) {
                            Task { await model.delete(note) }
                        } label: {
                            Label(CompanionCopy.delete, systemImage: "trash")
                        }
                    }
                    .accessibilityAction(named: CompanionCopy.delete) {
                        Task { await model.delete(note) }
                    }
                }
            }
        }
    }

    private var askBar: some View {
        VStack(spacing: Spacing.s1) {
            HStack(spacing: Spacing.s2) {
                TextField(CompanionCopy.askPlaceholder, text: $model.askText, axis: .vertical)
                    .font(.sfCallout)
                    .lineLimit(1...4)
                    .focused($isAskFocused)
                    .submitLabel(.send)
                    .onSubmit { open(question: nil) }
                    .padding(.horizontal, Spacing.s4)
                    .padding(.vertical, Spacing.s3)
                    .background(SummaryGlass.fill.opacity(0.8), in: .rect(cornerRadius: 22))
                CompanionSendButton(isEnabled: model.canAsk) { open(question: nil) }
            }
            if model.hasLoaded && !model.isOnDeviceAvailable {
                Button {
                    isShowingEngineOptions = true
                } label: {
                    HStack(spacing: Spacing.s1) {
                        Image(systemName: "bolt.fill")
                            .accessibilityHidden(true)
                        Text(CompanionCopy.seeOptions)
                        Image(systemName: "chevron.forward")
                            .accessibilityHidden(true)
                    }
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .frame(minHeight: Layout.minTouchTarget)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, CompanionLayout.margin)
        .padding(.vertical, Spacing.s3)
        .background(.ultraThinMaterial)
    }

    private func open(question: String?) {
        guard question != nil || model.canAsk else { return }
        isAskFocused = false
        let (thread, text) = model.startThread(question: question)
        guard !text.isEmpty else { return }
        activeChat = CompanionChatRoute(thread: thread, question: text)
    }

    private var scopeSheet: some View {
        NavigationStack {
            List {
                Section {
                    Button(CompanionCopy.allMaterials) {
                        Task { await model.resetScope() }
                    }
                } footer: {
                    Text(model.scopeLabel)
                }
                Section {
                    ForEach(model.materials) { material in
                        Button {
                            Task { await model.toggleScope(material) }
                        } label: {
                            HStack {
                                Text(material.title)
                                    .foregroundStyle(ColorTokens.textPrimary)
                                Spacer()
                                if model.isInScope(material) {
                                    Image(systemName: "checkmark")
                                        .foregroundStyle(ColorTokens.primary)
                                        .accessibilityHidden(true)
                                }
                            }
                        }
                        .accessibilityAddTraits(model.isInScope(material) ? .isSelected : [])
                    }
                }
            }
            .navigationTitle(CompanionCopy.scopeTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.commonDone.string) { isPickingScope = false }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func noteSheet(_ note: CompanionNote) -> some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s3) {
                    Text(note.question)
                        .font(.sfSubhead)
                        .foregroundStyle(ColorTokens.textPrimary)
                    Text(note.answer)
                        .font(.sfBody)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .textSelection(.enabled)
                    ForEach(note.citations) { citation in
                        Label(CompanionCopy.sourceLine(citation.materialTitle, citation.pageLabel ?? CompanionCopy.source), systemImage: "doc.text")
                            .font(.sfFootnote)
                            .foregroundStyle(ColorTokens.textSecondary)
                    }
                }
                .padding(CompanionLayout.margin)
                .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .navigationTitle(CompanionCopy.savedTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.commonDone.string) { openNote = nil }
                }
            }
        }
    }
}

struct CompanionChatRoute: Identifiable, Hashable {
    let id = UUID()
    let thread: CoachThread
    let question: String?

    static func == (lhs: CompanionChatRoute, rhs: CompanionChatRoute) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

#Preview("73 Coach home") {
    NavigationStack {
        CompanionHomeView(container: .previewing())
    }
}
