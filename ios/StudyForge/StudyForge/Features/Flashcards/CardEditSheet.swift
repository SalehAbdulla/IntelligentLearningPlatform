//
//  CardEditSheet.swift
//  StudyForge
//

import SwiftUI

struct CardEditSheet: View {

    let onSave: (String, String) -> Void

    @State private var front: String
    @State private var back: String
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focusedField: Field?

    private enum Field {
        case front
        case back
    }

    init(card: Flashcard, onSave: @escaping (String, String) -> Void) {
        self.onSave = onSave
        _front = State(initialValue: card.front)
        _back = State(initialValue: card.back)
    }

    private var canSave: Bool {
        !front.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !back.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s6) {
                    field(FlashcardCopy.editFront, text: $front, tint: ColorTokens.primary, systemImage: "questionmark.circle.fill", focus: .front)
                    field(FlashcardCopy.editBack, text: $back, tint: ColorTokens.success, systemImage: "lightbulb.fill", focus: .back)

                    if !canSave {
                        Label(FlashcardCopy.editEmpty, systemImage: "exclamationmark.circle.fill")
                            .font(.sfFootnote)
                            .foregroundStyle(ColorTokens.error)
                    }
                }
                .padding(Layout.screenMargin)
                .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .background(ColorTokens.surface)
            .navigationTitle(FlashcardCopy.editTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.commonCancel.string) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(FlashcardCopy.editSave) {
                        onSave(front, back)
                        dismiss()
                    }
                    .disabled(!canSave)
                }
            }
            .onAppear { focusedField = .front }
        }
    }

    private func field(_ label: String, text: Binding<String>, tint: Color, systemImage: String, focus: Field) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Label(label, systemImage: systemImage)
                .font(.sfSubhead)
                .foregroundStyle(tint)

            TextEditor(text: text)
                .font(.sfBody)
                .foregroundStyle(ColorTokens.textPrimary)
                .scrollContentBackground(.hidden)
                .focused($focusedField, equals: focus)
                .frame(minHeight: 110)
                .padding(Spacing.s2)
                .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
                .overlay(
                    RoundedRectangle(cornerRadius: Radius.m, style: .continuous)
                        .strokeBorder(focusedField == focus ? tint : ColorTokens.outline, lineWidth: focusedField == focus ? 1.5 : 1)
                )
                .accessibilityLabel(label)
        }
    }
}

#Preview("Edit card") {
    CardEditSheet(
        card: Flashcard(
            front: "What is 3NF?",
            back: "No transitive dependencies.",
            provenance: AIProvenance(materialId: "m", pageNumbers: [1], confidence: .high)
        ),
        onSave: { _, _ in }
    )
}
