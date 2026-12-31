//
//  SFPrimaryButton.swift
//  StudyForge
//
//  The single call-to-action button.
//
//  THREE THINGS THIS PREVENTS
//  --------------------------
//  1. **Double submission.** A sign-up that takes two seconds invites a second tap, and
//     the second `createUser` fails with `emailAlreadyInUse` — so the user is told their
//     brand-new account already exists. `isLoading` disables the control while the
//     request is in flight, which is a correctness fix, not a nicety.
//  2. **Truncated labels at large type.** The label wraps rather than shrinking, because
//     a CTA whose text is clipped at AX5 is unusable for the people who need AX5.
//  3. **An unlabelled spinner.** While loading, the accessibility label becomes the
//     in-progress message and the button reports `.isButton` plus a busy value, so
//     VoiceOver says what is happening instead of going silent.
//

import SwiftUI

struct SFPrimaryButton: View {

    let title: String

    /// Shows a spinner in place of the label and blocks interaction.
    var isLoading: Bool = false

    /// Caller-driven enablement (e.g. "the form is incomplete").
    var isEnabled: Bool = true

    let action: () -> Void

    /// Loading text, announced while the spinner is showing.
    var loadingTitle: String?

    /// Step 6: a larger hero-sized primary — the Home hero's "Start". Taller and a step up in
    /// type, the one call to action the dashboard is built around.
    var prominent: Bool = false

    private var isInteractive: Bool { isEnabled && !isLoading }

    var body: some View {
        Button(action: action) {
            ZStack {
                // The label stays in the layout while loading so the button does not
                // change height mid-request — a small jump that reads as a glitch.
                Text(title)
                    .font(prominent ? .sfTitleS : .sfBodyEmph)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .opacity(isLoading ? 0 : 1)

                if isLoading {
                    ProgressView()
                        .progressViewStyle(.circular)
                        .tint(ColorTokens.onError)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, prominent ? Spacing.s5 : Spacing.s4)
            .frame(minHeight: Layout.minTouchTarget)
            .foregroundStyle(ColorTokens.onError)
            .background(
                // `primaryFill`, not `primary`: white on the text-blue is 3.6:1, which fails AA for
                // a 17 pt label. The fill token is the same hue darkened until white clears it.
                ColorTokens.primaryFill,
                in: .rect(cornerRadius: Radius.m, style: .continuous)
            )
        }
        .disabled(!isInteractive)
        // Dimmed as a whole rather than re-filled: an earlier version set the *fill* to 45% of
        // the tint over the navy surface, which produced a murky dark blue that read as a broken
        // button rather than a disabled one. Fading the finished button — label included — is
        // what the system does, and it keeps the colour recognisable.
        .opacity(isInteractive ? 1 : 0.4)
        .animation(.easeInOut(duration: 0.2), value: isInteractive)
        // One element, one label — the spinner is decorative once the label carries the
        // meaning.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isLoading ? (loadingTitle ?? title) : title)
        .accessibilityAddTraits(.isButton)
        .accessibilityValue(isLoading ? L10n.commonLoading.string : "")
    }
}

// MARK: - Previews

#Preview("SFPrimaryButton states") {
    VStack(spacing: Spacing.s4) {
        SFPrimaryButton(title: "Create account") {}
        SFPrimaryButton(title: "Create account", isLoading: true) {}
        SFPrimaryButton(title: "Create account", isEnabled: false) {}
        SFPrimaryButton(
            title: "A deliberately very long button label to prove it wraps instead of clipping"
        ) {}
    }
    .padding(Layout.screenMargin)
}
