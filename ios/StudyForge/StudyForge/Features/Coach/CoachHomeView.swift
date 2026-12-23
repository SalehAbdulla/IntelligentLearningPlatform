//
//  CoachHomeView.swift
//  StudyForge
//
//  H01, `73_Coach_Home_{M2}` (docs/03 §H, P0). Suggestions, the library-scope chip, the ask bar
//  and the student's conversations.
//

import SwiftUI

// Accessibility: the header reads as one element (subtitle and the scope chip) and the empty state is
// announced as one statement. Each suggestion is already a button whose label is its own text.

struct CoachHomeView: View {

    let container: AppContainer

    @State private var viewModel: CoachHomeViewModel
    @State private var askedQuestion: String?
    @State private var showingChat = false
    @State private var showingScopePicker = false

    /// Bottom clearance of the floating tab bar, so the composer is not hidden behind it.
    @Environment(\.floatingBarClearance) private var floatingBarClearance

    /// H-5 — at AX3 the large navigation title "Study companion" truncated to "Study comp…"
    /// (iOS draws a large title on one line and shrinks it only so far). Switching to the inline
    /// bar at accessibility sizes — Apple's own guidance — lets the title sit in the bar and the
    /// content keep the height.
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    init(container: AppContainer) {
        self.container = container
        _viewModel = State(initialValue: CoachHomeViewModel(
            store: container.coach,
            materials: container.materials,
            service: container.coachService
        ))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s5) {
                if let error = viewModel.error {
                    SFErrorBanner(error: error, onRecover: { Task { await viewModel.load() } })
                }

                scopeChip
                suggestionChips
                threadList
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(ColorTokens.surface)
        // Step 3: the screen's own title (the tab says "Study"; this says what it IS). The
        // long intro paragraph and the "Your study path" heading + its screen are gone — the
        // path is a suggestion chip now, so there is no duplicate card.
        .navigationTitle(viewModel.title)
        // Inline at accessibility sizes: the large title truncated to "Study comp…" at AX3.
        .navigationBarTitleDisplayMode(dynamicTypeSize.isAccessibilitySize ? .inline : .large)
        .task { await viewModel.load() }
        #if DEBUG
        // Seeding or clearing demo data re-runs the coach's own load (see DemoDataCenter).
        .onReceive(NotificationCenter.default.publisher(for: .studyForgeDemoDataChanged)) { _ in
            Task { await viewModel.load() }
        }
        #endif
        .navigationDestination(isPresented: $showingChat) {
            CoachChatView(container: container, thread: nil, initialQuestion: askedQuestion)
        }
        // The composer is pinned to the bottom, above the tab bar, on a material background and
        // with keyboard-aware behaviour: `.safeAreaInset` lifts it with the keyboard for free.
        .safeAreaInset(edge: .bottom, spacing: 0) {
            askBar
                .padding(.horizontal, Layout.screenMargin)
                .padding(.vertical, Spacing.s3)
                .background(.ultraThinMaterial)
                .overlay(alignment: .top) {
                    Divider().overlay(ColorTokens.hairline)
                }
                // The composer sits ABOVE the floating tab bar: the shell published how much
                // bottom space the bar reserves, and this inset adds it so the field is not
                // hidden behind the glass (seen on the first render).
                .padding(.bottom, floatingBarClearance)
        }
        // The scope picker: which of the student's materials the companion can see. The scope
        // follows the library, so this is a read-only list — the way to change it is the Library
        // tab, and the sheet says so rather than offering a toggle that would not stick.
        .sheet(isPresented: $showingScopePicker) {
            CoachScopeSheet(materials: viewModel.materials)
        }
    }

    // MARK: Header

    /// The compact scope chip: "2 materials · 2 pages". Tapping it opens the scope picker.
    ///
    /// The scope follows the library, so the picker is a sheet that lists the materials the
    /// companion can see (a small scope view is overkill: the chip's job is to say what is in
    /// scope and to open the library when the student wants to change it). It IS a button
    /// because it now does something — the old field-shaped statement looked editable and was not.
    private var scopeChip: some View {
        Button {
            showingScopePicker = true
        } label: {
            HStack(spacing: Spacing.s2) {
                Image(systemName: "books.vertical")
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.primary)
                    .accessibilityHidden(true)

                Text(viewModel.scopeChipTitle)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textPrimary)
                    // At AX sizes the chip title wraps rather than clipping "3 materia…".
                    .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
                    .fixedSize(horizontal: false, vertical: true)

                Image(systemName: "chevron.forward")
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textTertiary)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, Spacing.s3)
            .padding(.vertical, dynamicTypeSize.isAccessibilitySize ? Spacing.s2 : 0)
            .frame(minHeight: Layout.minTouchTarget)
            // A capsule only fits one line; at AX sizes the title wraps, so the chip becomes a
            // rounded rectangle there.
            .background(
                ColorTokens.surfaceVariant,
                in: dynamicTypeSize.isAccessibilitySize
                    ? AnyShape(RoundedRectangle(cornerRadius: Radius.m, style: .continuous))
                    : AnyShape(Capsule())
            )
            .sfHairline(radius: dynamicTypeSize.isAccessibilitySize ? Radius.m : Radius.full)
        }
        .buttonStyle(.sfPress)
        .accessibilityLabel(viewModel.scopeLabel)
        .accessibilityHint(L10n.coachScopePickerTitle.string)
    }

    // MARK: Ask bar

    private var askBar: some View {
        HStack(spacing: Spacing.s2) {
            SFTextField(
                label: viewModel.title,
                text: $viewModel.askText,
                placeholder: viewModel.askPlaceholder,
                submitLabel: .send,
                autocorrectionDisabled: false,
                onSubmit: { ask() },
                // The screen's large title already says "Study companion"; the field's drawn
                // label sat directly under it — the same words twice. The label is still the
                // control's accessibility label, only the visible copy is off.
                showsLabel: false
            )

            // The frame's circular send button beside the field, rather than a full-width CTA
            // underneath it: the composer is where a student keeps typing, so the action belongs
            // against the words, at thumb height.
            Button {
                ask()
            } label: {
                Image(systemName: "arrow.up")
                    .font(.sfBodyEmph)
                    .foregroundStyle(
                        viewModel.canAsk ? ColorTokens.textPrimary : ColorTokens.textTertiary
                    )
                    .frame(width: Layout.minTouchTarget, height: Layout.minTouchTarget)
                    .background(
                        viewModel.canAsk ? ColorTokens.primaryContainer : ColorTokens.fieldFill,
                        in: .circle
                    )
            }
            .buttonStyle(.plain)
            .disabled(!viewModel.canAsk)
            .accessibilityLabel(viewModel.askTitle)
        }
    }

    // MARK: Suggestions (H01)

    /// The suggestion chips: a horizontal scroller of SHORT, icon-led prompts.
    ///
    /// They used to be four full-width cards each ending in a chevron, which read like a list
    /// of data the app owned rather than four things to say. As chips they are clearly
    /// examples. And when the library is empty there is nothing to ask about, so the row is
    /// hidden rather than offering questions about material that does not exist.
    @ViewBuilder
    private var suggestionChips: some View {
        if viewModel.hasLibrary {
            VStack(alignment: .leading, spacing: Spacing.s2) {
                Text(viewModel.tryAskingExamplesTitle)
                    .font(.sfSubhead)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .accessibilityAddTraits(.isHeader)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: Spacing.s2) {
                        ForEach(viewModel.suggestionChips) { chip in
                            Button {
                                ask(chip.prompt)
                            } label: {
                                HStack(spacing: Spacing.s2) {
                                    Image(systemName: chip.systemImage)
                                        .font(.sfFootnote)
                                        .foregroundStyle(ColorTokens.primary)
                                        .accessibilityHidden(true)
                                    Text(chip.title)
                                        .font(.sfCallout)
                                        .foregroundStyle(ColorTokens.textPrimary)
                                        .lineLimit(1)
                                }
                                .padding(.horizontal, Spacing.s3)
                                .frame(minHeight: Layout.minTouchTarget)
                                .background(ColorTokens.surfaceVariant, in: .capsule)
                                .sfHairline(radius: Radius.full)
                            }
                            .buttonStyle(.sfPress)
                            .accessibilityLabel(chip.prompt)
                        }
                    }
                    .padding(.vertical, Spacing.s1)
                }
                .scrollClipDisabled()
            }
        }
    }

    // MARK: Conversations

    @ViewBuilder
    private var threadList: some View {
        if viewModel.isLoading {
            ProgressView().frame(maxWidth: .infinity)
        } else if viewModel.isEmpty {
            VStack(alignment: .leading, spacing: Spacing.s2) {
                HStack(spacing: Spacing.s2) {
                    Image(systemName: "sparkles")
                        .font(.sfTitleM)
                        .foregroundStyle(ColorTokens.primary)
                        .accessibilityHidden(true)

                    Text(viewModel.emptyTitle)
                        .font(.sfBodyEmph)
                        .foregroundStyle(ColorTokens.textPrimary)
                }

                Text(viewModel.emptyBody)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Spacing.s4)
            .sfElevation(.card)
            .accessibilityElement(children: .combine)
        } else {
            VStack(alignment: .leading, spacing: Spacing.s2) {
                ForEach(viewModel.threads) { thread in
                    NavigationLink {
                        CoachChatView(container: container, thread: thread, initialQuestion: nil)
                    } label: {
                        Label(thread.title, systemImage: "bubble.left")
                            .font(.sfBody)
                            .foregroundStyle(ColorTokens.textPrimary)
                            .lineLimit(2)
                            .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
                    }
                }
            }
        }
    }

    // MARK: Actions

    private func ask() {
        let question = viewModel.askText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty else { return }
        askedQuestion = question
        viewModel.askText = ""
        showingChat = true
    }

    private func ask(_ question: String) {
        askedQuestion = question
        showingChat = true
    }
}

// MARK: - Previews

#Preview("H01 Coach home") {
    NavigationStack {
        CoachHomeView(container: .previewing())
    }
}

#Preview("H01 Coach home: empty library, AX3") {
    NavigationStack {
        CoachHomeView(container: .previewing(materials: InMemoryMaterialStore()))
    }
    .dynamicTypeSize(.accessibility3)
}
