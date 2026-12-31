//
//  StaffAnnouncementComposerView.swift
//  StudyForge
//
//  F14-g — the tutor/admin "Send a notification" composer, reached from the Profile screen.
//
//  WHY THE SEND CONTROL IS PINNED AND EXPLAINS ITSELF
//  --------------------------------------------------
//  The same rule B01/B02 follow: a disabled primary button on its own is a dead end, so the Send
//  button is pinned below the scroll and a single line says what is still missing (audience, title,
//  message). The recipient count is derived from the roster the rest of the admin surfaces use —
//  never typed.
//

import SwiftUI

struct StaffAnnouncementComposerView: View {

    @State private var viewModel: StaffAnnouncementComposerViewModel

    /// The floating tab bar's reserved height. This is a PUSHED screen inside a tab's stack, so
    /// the shell's `SFTabBar` floats over the bottom: without this the Send bar sits BEHIND it
    /// (reported 25 Dec 2026 — "I still don't see the send notification button"). Padding the
    /// bar's bottom by the clearance floats it above the tab bar.
    @Environment(\.floatingBarClearance) private var floatingBarClearance

    /// Whether the "are you sure" dialog is up — Send opens it, and only the confirm sends.
    @State private var isConfirmingSend = false

    init(viewModel: StaffAnnouncementComposerViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    /// The scroll id of the message section — picking an audience scrolls you down to it.
    private static let messageSectionID = "staff-message-section"

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s6) {
                    if let error = viewModel.error {
                        Text(error)
                            .font(.sfFootnote)
                            .foregroundStyle(ColorTokens.error)
                    }
                    if let sent = viewModel.sentConfirmation {
                        sentBanner(sent)
                    }
                    audienceSection(proxy: proxy)
                    messageSection
                }
                .padding(Layout.screenMargin)
                .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .background(ColorTokens.surface)
        .safeAreaInset(edge: .bottom) { sendBar }
        .navigationTitle(L10n.staffSend.string)
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.load() }
        // "Are you sure?" — a send lands in someone else's inbox and cannot be recalled, so the
        // dialog states who it is for, the title and the message before it goes.
        .confirmationDialog(
            viewModel.confirmTitle,
            isPresented: $isConfirmingSend,
            titleVisibility: .visible
        ) {
            Button(viewModel.confirmActionTitle) {
                Task { await viewModel.send() }
            }
            Button(viewModel.confirmCancelTitle, role: .cancel) {}
        } message: {
            Text(viewModel.confirmMessage)
        }
    }

    // MARK: Sections

    private func audienceSection(proxy: ScrollViewProxy) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            sectionTitle(L10n.staffAudience.string)

            // Quick audiences: roles (+ everyone for an admin).
            ForEach(quickAudiences, id: \.key) { option in
                audienceRow(option, proxy: proxy)
            }

            // A specific user — search by name or email so a long roster stays usable.
            subsectionTitle(L10n.staffSpecificUser.string)
            SFTextField(
                label: L10n.staffSearchUsers.string,
                text: Binding(
                    get: { viewModel.userQuery },
                    // Going through `setUserQuery` resets the page, so each new search starts at the
                    // top of its matches instead of staying in a page the new search no longer has.
                    set: { viewModel.setUserQuery($0) }
                ),
                placeholder: L10n.staffSearchUsersPlaceholder.string,
                autocapitalization: .never
            )
            if viewModel.userOptions.isEmpty {
                Text(L10n.staffNoUsersFound.string)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
            } else {
                // A roster can be 10,000 accounts: only one page is drawn, with the match count and
                // a "Show more" — narrow by typing to get to anyone quickly.
                if viewModel.matchingUserCount > viewModel.visibleUserOptions.count {
                    Text(L10n.staffUserMatchCount.string(viewModel.matchingUserCount))
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textSecondary)
                }
                ForEach(viewModel.visibleUserOptions, id: \.key) { option in
                    audienceRow(option, proxy: proxy)
                }
                if viewModel.moreUsersCount > 0 {
                    Button(L10n.staffShowMoreUsers.string(viewModel.moreUsersCount)) {
                        viewModel.showMoreUsers()
                    }
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.primary)
                    .frame(minHeight: Layout.minTouchTarget)
                }
            }

            // Groups.
            if !groupAudiences.isEmpty {
                subsectionTitle(L10n.staffGroups.string)
                ForEach(groupAudiences, id: \.key) { option in
                    audienceRow(option, proxy: proxy)
                }
            }
        }
    }

    private var quickAudiences: [StaffAudience] {
        viewModel.audienceOptions.filter {
            switch $0 {
            case .role, .everyone: true
            case .user, .group: false
            }
        }
    }

    private var groupAudiences: [StaffAudience] {
        viewModel.audienceOptions.filter {
            if case .group = $0 { return true }
            return false
        }
    }

    private func audienceRow(_ option: StaffAudience, proxy: ScrollViewProxy) -> some View {
        let isSelected = viewModel.selectedAudience?.key == option.key
        return Button {
            // Tap to pick; tap the picked row again to un-pick it (change your mind).
            let wasSelected = viewModel.selectedAudience?.key == option.key
            viewModel.toggle(option)
            // Choose a recipient → the next thing you need is the message, so move the view down
            // to it instead of leaving you to scroll a 16-row audience list by hand.
            if !wasSelected && viewModel.selectedAudience != nil {
                withAnimation { proxy.scrollTo(Self.messageSectionID, anchor: .top) }
            }
        } label: {
            HStack(spacing: Spacing.s3) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isSelected ? ColorTokens.primary : ColorTokens.textSecondary)
                VStack(alignment: .leading, spacing: 2) {
                    Text(option.title).font(.sfBodyEmph).foregroundStyle(ColorTokens.textPrimary)
                    Text(recipientCountLabel(option))
                        .font(.sfFootnote).foregroundStyle(ColorTokens.textSecondary)
                }
                Spacer(minLength: 0)
            }
            .padding(Spacing.s3)
            .frame(minHeight: Layout.minTouchTarget)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .background(
            RoundedRectangle(cornerRadius: Radius.m)
                .stroke(isSelected ? ColorTokens.primary : ColorTokens.outline,
                        lineWidth: isSelected ? 2 : 1)
        )
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func recipientCountLabel(_ option: StaffAudience) -> String {
        // A named user shows the email (you send to one person — "1 person" says nothing, and
        // the address tells two same-named people apart and confirms what you meant).
        if let email = option.emailDetail {
            return email
        }
        let count = viewModel.recipientCount(for: option)
        return count == 1 ? L10n.staffOneRecipient.string : L10n.staffRecipientCount.string(count)
    }

    private var messageSection: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            sectionTitle(L10n.staffMessage.string)
            SFTextField(
                label: "Title",
                text: $viewModel.title,
                placeholder: L10n.staffTitlePlaceholder.string,
                autocapitalization: .sentences
            )

            // The message is a TEXT AREA (a `TextEditor`), not a one-line input — it is the body
            // of the notification and can run a few lines. It wears the same field chrome as
            // `SFTextField` so it reads as the same kind of control, with a live twitter-style
            // counter (300 characters, decrements as you type) under it.
            VStack(alignment: .leading, spacing: Spacing.s2) {
                Text(L10n.staffMessage.string)
                    .font(.sfSubhead)
                    .foregroundStyle(ColorTokens.textSecondary)

                TextEditor(text: $viewModel.message)
                    .font(.sfBody)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .frame(minHeight: Spacing.s12 * 4)
                    .scrollContentBackground(.hidden)
                    .sfFieldBackground(hasError: false)
                    .autocorrectionDisabled(false)
                    .accessibilityLabel(L10n.staffMessage.string)
                    .accessibilityValue(viewModel.messageCounter)

                HStack(spacing: Spacing.s2) {
                    if !viewModel.message.isEmpty {
                        Text(L10n.staffMessagePlaceholder.string)
                            .font(.sfFootnote)
                            .foregroundStyle(ColorTokens.textTertiary)
                    }
                    Spacer(minLength: 0)
                    Text(viewModel.messageCounter)
                        .font(.sfFootnote)
                        .foregroundStyle(viewModel.messageRemaining == 0
                            ? ColorTokens.error
                            : ColorTokens.textSecondary)
                        .accessibilityLabel(L10n.staffMessageCounterA11y.string(viewModel.messageRemaining))
                }
            }
        }
        .id(Self.messageSectionID)
    }

    private var sendBar: some View {
        VStack(spacing: Spacing.s2) {
            if let needed = viewModel.stillNeeded {
                Text(needed)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else if let summary = viewModel.recipientSummary {
                HStack(spacing: Spacing.s2) {
                    Text(summary)
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textSecondary)
                    Spacer(minLength: 0)
                    // Change your mind: clear the picked audience (tapping the picked row again does
                    // the same, this is the discoverable way).
                    Button(L10n.staffClearAudience.string) {
                        viewModel.selectedAudience = nil
                    }
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.primary)
                    .accessibilityLabel(L10n.staffClearAudience.string)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            SFPrimaryButton(
                title: L10n.staffSendButton.string,
                isLoading: false,
                isEnabled: viewModel.canSend,
                action: { isConfirmingSend = true }
            )
        }
        .padding(.horizontal, Layout.screenMargin)
        .padding(.top, Spacing.s3)
        // Float the Send bar ABOVE the shell's floating tab bar instead of behind it.
        .padding(.bottom, max(Spacing.s3, floatingBarClearance))
        .background(ColorTokens.surface)
    }

    private func sentBanner(_ text: String) -> some View {
        HStack(spacing: Spacing.s2) {
            Image(systemName: "checkmark.circle.fill").foregroundStyle(ColorTokens.success)
            Text(text).font(.sfFootnote).foregroundStyle(ColorTokens.textPrimary)
            Spacer(minLength: 0)
        }
        .padding(Spacing.s3)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
        .accessibilityElement(children: .combine)
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text)
            .font(.sfTitleS)
            .foregroundStyle(ColorTokens.textPrimary)
    }

    private func subsectionTitle(_ text: String) -> some View {
        Text(text)
            .font(.sfSubhead)
            .foregroundStyle(ColorTokens.textSecondary)
            .padding(.top, Spacing.s2)
    }
}