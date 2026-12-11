//
//  SFFieldStyle.swift
//  StudyForge
//
//  The shared chrome for form fields.
//
//  WHY THIS EXISTS AS ITS OWN FILE
//  ------------------------------
//  `SFTextField` and `SFPasswordField` must look identical — same height, radius,
//  border weight, error colour. Duplicating that styling in two files guarantees they
//  eventually diverge, and "the password field looks slightly different" is exactly the
//  kind of drift nobody notices until a marker does. One modifier, both fields.
//

import SwiftUI

/// Background, padding, and the error-aware border for a form field.
///
/// Applied to the field itself (or to the row containing a field and its trailing
/// button) so the tappable area and the visible box stay the same rectangle.
struct SFFieldBackground: ViewModifier {

    /// Drives both the border colour and its weight.
    ///
    /// The weight change matters as much as the colour: relying on red alone fails
    /// WCAG 1.4.1 for colour-vision-deficient users, so a heavier border is a second,
    /// non-colour signal.
    let hasError: Bool

    /// Draws the focus ring.
    var isFocused: Bool = false

    /// Error beats focus. A field that is both wrong and being edited still has to show that it
    /// is wrong, or the correction the student is typing into it looks accepted.
    private var borderColor: Color {
        if hasError { return ColorTokens.error }
        return isFocused ? ColorTokens.primary : .clear
    }

    private var borderWidth: CGFloat {
        hasError ? 1.5 : (isFocused ? 1.5 : 0)
    }

    func body(content: Content) -> some View {
        content
            .padding(.horizontal, Spacing.s4)
            // No vertical padding: the box owns its height. Padding *around* a 44 pt minimum is
            // what made the password field 68 pt tall while the text fields stayed at 44 — the
            // eye button was 44 pt on its own, so the padding stacked on top of it. Every field
            // now shares one height and centres its content inside it.
            .frame(minHeight: Layout.fieldHeight)
            .background(ColorTokens.fieldFill, in: .rect(cornerRadius: Radius.m))
            .overlay {
                // Filled, not outlined: a resting border on a dark surface reads as a web form.
                // The border appears only when it is carrying information — focus or error.
                RoundedRectangle(cornerRadius: Radius.m)
                    .strokeBorder(borderColor, lineWidth: borderWidth)
            }
            .animation(.easeInOut(duration: 0.2), value: isFocused)
            .animation(.easeInOut(duration: 0.2), value: hasError)
    }
}

extension View {
    /// Applies the standard form-field chrome.
    func sfFieldBackground(hasError: Bool, isFocused: Bool = false) -> some View {
        modifier(SFFieldBackground(hasError: hasError, isFocused: isFocused))
    }
}

/// The feedback line that sits under a form field.
///
/// Extracted into this file for the same reason `SFFieldBackground` is here: B01 adds a
/// quoted picker and a segmented control, and three controls that each invent their own
/// error line is exactly the drift this file exists to prevent. Exactly one of error /
/// hint is ever shown, so a field cannot contradict itself.
struct SFFieldFeedback: View {

    /// Validation message. Non-nil means the control is in an error state.
    let error: String?

    /// Guidance shown when there is no error.
    let hint: String?

    /// Renders the hint as met: a tick plus the same words.
    var isHintSatisfied: Bool = false

    var body: some View {
        if let error {
            Label {
                Text(error).font(.sfFootnote)
            } icon: {
                Image(systemName: "exclamationmark.circle.fill")
            }
            .foregroundStyle(ColorTokens.error)
            // Colour is not the only signal — the icon and the text carry the meaning,
            // which matters at WCAG 1.4.1 for anyone with a colour-vision deficiency.
            //
            // Hidden from VoiceOver because the message is already spoken as part of the
            // control's own accessibility label; announcing it twice is noise.
            .accessibilityHidden(true)
        } else if let hint, isHintSatisfied {
            // The rule stays on screen once met. Deleting it is the common pattern and the
            // wrong one: the words are the guarantee, and a tick on its own is not readable
            // without colour vision.
            Label {
                Text(hint).font(.sfFootnote)
            } icon: {
                Image(systemName: "checkmark.circle.fill")
            }
            .foregroundStyle(ColorTokens.successText)
            .accessibilityHidden(true)
            .animation(.easeInOut(duration: 0.2), value: isHintSatisfied)
        } else if let hint {
            Text(hint)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textSecondary)
                .accessibilityHidden(true)
        }
    }
}

