//
//  SavedCardsView.swift
//  StudyForge
//
//  F13 — "Payment methods": the cards saved for this simulated checkout, plus the add-card sheet.
//
//  WHY A NEW SCREEN RATHER THAN A PANEL ON L10
//  -------------------------------------------
//  L10 already lists the methods that appear in the billing history, and those are facts about
//  receipts. A saved card is a different thing: something the student created, can promote to
//  default and can delete. Mixing the two would let "Remove" look like it deletes a receipt.
//
//  WHAT THIS SCREEN CANNOT DO
//  --------------------------
//  It does not charge anything and is not wired into checkout; the two honesty lines at the bottom
//  say so.
//

import SwiftUI

struct SavedCardsView: View {

    @State private var viewModel: SavedCardsViewModel
    @State private var showingAddCard = false

    init(uid: String, store: any SavedCardStore) {
        _viewModel = State(initialValue: SavedCardsViewModel(uid: uid, store: store))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {
                if let error = viewModel.error {
                    SFErrorBanner(error: error, onRecover: { Task { await viewModel.load() } })
                }

                if viewModel.isEmpty && !viewModel.isLoading {
                    emptyState
                } else {
                    cardsPanel
                }

                SFPrimaryButton(title: viewModel.addTitle) {
                    showingAddCard = true
                }

                notes
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(ColorTokens.surface)
        // Deliberately NOT `.inline`: the brief asks for a large title, and this is a root-level
        // screen rather than a sheet, so the large title is the right hierarchy.
        .navigationTitle(viewModel.title)
        .task { await viewModel.load() }
        .sheet(isPresented: $showingAddCard) {
            AddCardSheet(viewModel: viewModel)
        }
    }

    // MARK: Cards

    private var cardsPanel: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(viewModel.cards.enumerated()), id: \.element.id) { index, card in
                if index > 0 {
                    Divider()
                        .overlay(ColorTokens.outline)
                }
                cardRow(card)
            }
        }
        .padding(.horizontal, Spacing.s4)
        .padding(.vertical, Spacing.s2)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
    }

    /// One card: the mark, the masked number and expiry, the default badge, and the actions menu.
    ///
    /// The text block is ONE VoiceOver element (number, expiry, holder and default state in a
    /// single sentence) while the menu is its own focus stop — a combined row would otherwise
    /// swallow the only control on it.
    private func cardRow(_ card: SavedCard) -> some View {
        HStack(spacing: Spacing.s3) {
            Image(systemName: "creditcard.fill")
                .font(.sfBody)
                .foregroundStyle(ColorTokens.textSecondary)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: Spacing.s1) {
                Text(viewModel.cardLine(card))
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)

                Text(viewModel.expiryLine(card))
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel(viewModel.rowAccessibilityLabel(card))

            Spacer(minLength: Spacing.s2)

            if card.isDefault {
                SFBadge(title: viewModel.defaultBadge, systemImage: "checkmark.seal.fill")
            }

            Menu {
                Button(viewModel.setDefaultTitle) {
                    Task { await viewModel.setDefault(card) }
                }
                .disabled(card.isDefault)

                Button(viewModel.removeTitle, role: .destructive) {
                    Task { await viewModel.remove(card) }
                }
            } label: {
                Image(systemName: "ellipsis.circle")
                    .font(.sfBody)
                    .foregroundStyle(ColorTokens.primary)
                    .frame(width: Layout.minTouchTarget, height: Layout.minTouchTarget)
                    .contentShape(.rect)
            }
            .accessibilityLabel(viewModel.actionsAccessibilityLabel(card))
        }
        .frame(minHeight: Layout.minTouchTarget)
        .padding(.vertical, Spacing.s2)
    }

    // MARK: Empty state

    private var emptyState: some View {
        VStack(spacing: Spacing.s3) {
            Image(systemName: "creditcard")
                .font(.sfTitleL)
                .foregroundStyle(ColorTokens.textTertiary)
                .accessibilityHidden(true)

            Text(viewModel.emptyTitle)
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textPrimary)
                .multilineTextAlignment(.center)

            Text(viewModel.emptyBody)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(Spacing.s6)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
        .accessibilityElement(children: .combine)
    }

    // MARK: Notes

    /// The two promises this screen makes: what it keeps, and that nothing is charged.
    private var notes: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.s2) {
                Image(systemName: "lock.fill")
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textTertiary)
                    .accessibilityHidden(true)

                Text(viewModel.securityNote)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)

            Text(viewModel.simulatedNote)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: - Add a card

/// The add-card sheet: number, expiry, CVV and holder, with the refusal shown on the field that
/// caused it.
///
/// The draft lives in `@State` here and is discarded on success; `AddCardDraft` is not `Codable`,
/// so nothing about the number or the CVV can outlive this view.
private struct AddCardSheet: View {

    let viewModel: SavedCardsViewModel

    @Environment(\.dismiss) private var dismiss

    @State private var draft = AddCardDraft()
    @State private var rejection: SavedCardValidationError?
    @State private var isSaving = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s5) {
                    SFTextField(
                        label: viewModel.numberLabel,
                        text: $draft.number,
                        placeholder: viewModel.numberPlaceholder,
                        hint: viewModel.testCardHint,
                        error: numberError,
                        keyboard: .numberPad,
                        autocapitalization: .never
                    )

                    SFTextField(
                        label: viewModel.expiryLabel,
                        text: $draft.expiry,
                        placeholder: viewModel.expiryPlaceholder,
                        error: expiryError,
                        keyboard: .numberPad,
                        autocapitalization: .never
                    )

                    SFTextField(
                        label: viewModel.cvvLabel,
                        text: $draft.cvv,
                        placeholder: viewModel.cvvPlaceholder,
                        error: errorMessage(for: .invalidCVV),
                        keyboard: .numberPad,
                        autocapitalization: .never
                    )

                    SFTextField(
                        label: viewModel.holderLabel,
                        text: $draft.holderName,
                        placeholder: viewModel.holderPlaceholder,
                        error: errorMessage(for: .missingHolder),
                        keyboard: .default,
                        contentType: .name,
                        autocapitalization: .words,
                        autocorrectionDisabled: false
                    )

                    SFPrimaryButton(
                        title: viewModel.saveTitle,
                        isLoading: isSaving,
                        action: save
                    )

                    Text(viewModel.securityNote)
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(Layout.screenMargin)
                .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .background(ColorTokens.surface)
            .onChange(of: draft.number) { _, value in
                let formatted = SavedCardsViewModel.formattedNumber(value)
                if formatted != value { draft.number = formatted }
            }
            .onChange(of: draft.expiry) { _, value in
                let formatted = SavedCardsViewModel.formattedExpiry(value)
                if formatted != value { draft.expiry = formatted }
            }
            .onChange(of: draft.cvv) { _, value in
                let formatted = String(SavedCardsViewModel.digits(in: value).prefix(SavedCardsViewModel.securityCodeLength(for: draft.number)))
                if formatted != value { draft.cvv = formatted }
            }
            .navigationTitle(viewModel.addTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(viewModel.cancelTitle) { dismiss() }
                }
            }
        }
    }

    /// The sentence to show on the field that caused `error`, or `nil` for every other field —
    /// so exactly one message is on screen at a time.
    private func errorMessage(for error: SavedCardValidationError) -> String? {
        rejection == error ? rejection.map(viewModel.message(for:)) : nil
    }

    /// The expiry field owns two refusals: an unreadable date and a date in the past.
    private var expiryError: String? {
        // Said as soon as the date is complete, without waiting for Save.
        if draft.expiry.count == 5 {
            guard let date = SavedCardsViewModel.expiry(from: draft.expiry) else {
                return viewModel.message(for: .invalidExpiry)
            }
            let today = Calendar.current.dateComponents([.year, .month], from: .now)
            if (date.year, date.month) < (today.year ?? 0, today.month ?? 0) {
                return viewModel.message(for: .expired)
            }
            return nil
        }
        guard let rejection, rejection == .invalidExpiry || rejection == .expired else { return nil }
        return viewModel.message(for: rejection)
    }

    /// Said after Save, and cleared as soon as the number is long enough.
    private var numberError: String? {
        let digits = SavedCardsViewModel.digits(in: draft.number)
        if SavedCardsViewModel.isValidNumber(digits) { return nil }
        return errorMessage(for: .invalidNumber)
    }

    private func save() {
        Task {
            isSaving = true
            defer { isSaving = false }

            switch await viewModel.add(draft) {
            case .saved:
                // The draft is cleared before the sheet closes: a re-opened sheet must never come
                // back holding the number that was just saved.
                draft = AddCardDraft()
                rejection = nil
                dismiss()
            case .rejected(let error):
                rejection = error
            case .failed:
                // Nothing was written; the screen behind the sheet shows the app's error banner.
                rejection = nil
                dismiss()
            }
        }
    }
}

// MARK: - Preview

#Preview("Payment methods") {
    NavigationStack {
        SavedCardsView(
            uid: "preview",
            store: InMemorySavedCardStore(seededWith: [
                "preview": [
                    SavedCard(
                        brand: "Visa",
                        last4: "4242",
                        expiryMonth: 12,
                        expiryYear: 2028,
                        holderName: "Test Cardholder",
                        isDefault: true
                    ),
                ],
            ])
        )
    }
}
