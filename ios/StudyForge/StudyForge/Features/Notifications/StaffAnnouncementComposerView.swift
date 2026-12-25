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

    init(viewModel: StaffAnnouncementComposerViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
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
                audienceSection
                messageSection
                targetSection
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(ColorTokens.surface)
        .safeAreaInset(edge: .bottom) { sendBar }
        .navigationTitle(L10n.staffSend.string)
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.load() }
    }

    // MARK: Sections

    private var audienceSection: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            sectionTitle(L10n.staffAudience.string)
            ForEach(viewModel.audienceOptions, id: \.key) { option in
                let isSelected = viewModel.selectedAudience?.key == option.key
                Button {
                    viewModel.selectedAudience = option
                } label: {
                    HStack(spacing: Spacing.s3) {
                        Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(isSelected ? ColorTokens.primary : ColorTokens.textSecondary)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(option.title).font(.sfBodyEmph).foregroundStyle(ColorTokens.textPrimary)
                            Text("\(viewModel.recipientCount(for: option))")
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
        }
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
            SFTextField(
                label: L10n.staffMessage.string,
                text: $viewModel.message,
                placeholder: L10n.staffMessagePlaceholder.string,
                autocapitalization: .sentences
            )
        }
    }

    private var targetSection: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            sectionTitle(L10n.staffTarget.string)
            targetRow(nil, title: L10n.staffTargetNone.string)
            ForEach(NotificationTarget.allCases, id: \.self) { target in
                targetRow(target, title: targetTitle(target))
            }
        }
    }

    private func targetRow(_ target: NotificationTarget?, title: String) -> some View {
        let isSelected = viewModel.target == target
        return Button {
            viewModel.target = target
        } label: {
            HStack(spacing: Spacing.s3) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isSelected ? ColorTokens.primary : ColorTokens.textSecondary)
                Text(title).font(.sfBody).foregroundStyle(ColorTokens.textPrimary)
                Spacer(minLength: 0)
            }
            .padding(.vertical, Spacing.s2)
            .frame(minHeight: Layout.minTouchTarget)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var sendBar: some View {
        VStack(spacing: Spacing.s2) {
            if let needed = viewModel.stillNeeded {
                Text(needed)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else if let summary = viewModel.recipientSummary {
                Text(summary)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            SFPrimaryButton(
                title: L10n.staffSendButton.string,
                isLoading: false,
                isEnabled: viewModel.canSend,
                action: { Task { await viewModel.send() } }
            )
        }
        .padding(.horizontal, Layout.screenMargin)
        .padding(.vertical, Spacing.s3)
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

    private func targetTitle(_ target: NotificationTarget) -> String {
        switch target {
        case .flashcards: L10n.tabStudy.string
        case .quiz: L10n.notificationKindQuizDue.string
        case .plan: L10n.tabHome.string
        case .group: L10n.tabStudy.string
        case .progress: L10n.tabProgress.string
        }
    }
}