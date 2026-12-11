//
//  SFPasswordField.swift
//  StudyForge
//
//  A labelled secure field with a reveal toggle.
//
//  THE FOCUS QUIRK, AND WHY IT IS HANDLED HERE
//  -------------------------------------------
//  SwiftUI cannot toggle secure entry on one control: you must swap `SecureField` for
//  `TextField`. Swapping replaces the underlying UIKit view, which drops first-responder
//  status, so naively toggling visibility dismisses the keyboard mid-typing and loses
//  the caret. The toggle therefore re-asserts focus, which is the difference between a
//  usable reveal button and an infuriating one.
//
//  The reveal control is also a full 44 pt target, not a bare eye glyph, and it
//  announces its own state ("Show password" / "Hide password") rather than just "eye".
//

import SwiftUI

struct SFPasswordField: View {

    let label: String
    @Binding var text: String

    var placeholder: String = ""
    var hint: String?
    var error: String?

    /// `.newPassword` on sign-up so iOS offers a strong password; `.password` on log-in
    /// so it offers the saved one. Getting this backwards makes the Keychain prompt
    /// offer the wrong action.
    var contentType: UITextContentType? = .password

    var submitLabel: SubmitLabel = .go
    var onSubmit: () -> Void = {}

    /// Draw the label above the field. See `SFTextField.showsLabel`.
    var showsLabel: Bool = true

    /// Turns the hint into a satisfied state: green tick plus the same words.
    ///
    /// The words do not change — only the tick and the colour do, so the rule stays readable
    /// for anyone who cannot distinguish the green, and the hint does not vanish the moment it
    /// is met. `SFFieldFeedback` renders it; this only reports the state.
    var isHintSatisfied: Bool = false

    @State private var isRevealed = false
    @FocusState private var isFocused: Bool

    private var hasError: Bool { error != nil }

    private var accessibilityDescription: String {
        var parts = [label]
        if hasError, let error { parts.append(error) }
        else if let hint { parts.append(hint) }
        return parts.joined(separator: ". ")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {

            if showsLabel {
                Text(label)
                    .font(.sfSubhead)
                    .foregroundStyle(ColorTokens.textSecondary)
            }

            HStack(spacing: Spacing.s2) {
                Group {
                    if isRevealed {
                        TextField(placeholder, text: $text)
                    } else {
                        SecureField(placeholder, text: $text)
                    }
                }
                .font(.sfBody)
                .foregroundStyle(ColorTokens.textPrimary)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .textContentType(contentType)
                .submitLabel(submitLabel)
                .focused($isFocused)
                .onSubmit(onSubmit)
                .accessibilityLabel(accessibilityDescription)

                Button {
                    let hadFocus = isFocused
                    isRevealed.toggle()
                    // The control was just replaced; put the caret back. Deferred by one
                    // turn of the run loop so SwiftUI has installed the new field first.
                    if hadFocus {
                        Task { @MainActor in isFocused = true }
                    }
                } label: {
                    Image(systemName: isRevealed ? "eye.slash" : "eye")
                        .font(.sfBody)
                        .foregroundStyle(ColorTokens.textSecondary)
                        // Width only, stretched to the box's height. A 44×44 button here is what
                        // made this row taller than every other field; the target is the whole
                        // row, which is more than 44 pt tall and easier to hit.
                        .frame(width: Layout.minTouchTarget)
                        .frame(maxHeight: .infinity)
                        .contentShape(.rect)
                }
                .accessibilityLabel(isRevealed ? L10n.commonHidePassword.string : L10n.commonShowPassword.string)
                .accessibilityAddTraits(.isButton)
            }
            .sfFieldBackground(hasError: hasError, isFocused: isFocused)

            // Feedback comes from the shared field chrome, so a password field and a text
            // field cannot render the same error two different ways.
            SFFieldFeedback(error: error, hint: hint, isHintSatisfied: isHintSatisfied)
        }
    }
}

// MARK: - Previews

#Preview("SFPasswordField states") {
    @Previewable @State var empty = ""
    @Previewable @State var weak = "abc"

    return ScrollView {
        VStack(alignment: .leading, spacing: Spacing.s6) {
            SFPasswordField(label: "Password", text: $empty, placeholder: "••••••••")

            SFPasswordField(
                label: "Password",
                text: $weak,
                placeholder: "••••••••",
                error: "Use at least 8 characters so your account stays secure."
            )
        }
        .padding(Layout.screenMargin)
    }
}
