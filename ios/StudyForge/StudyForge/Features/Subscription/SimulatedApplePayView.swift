import SwiftUI

struct SimulatedApplePayView: View {
    let amount: String
    let onResult: (PaymentViewModel.DemoResult) -> Void

    @State private var showingFaceID = false

    /// Where VoiceOver lands after the Face ID step replaces the entry step.
    ///
    /// The student activates "Confirm with Face ID" and the control under their finger disappears,
    /// which strands VoiceOver focus. Moving it to the confirm action keeps the two-step sheet
    /// usable without sight. Deliberately scoped to this sheet: a blanket focus change elsewhere
    /// would fight `.accessibilityElement(children: .combine)` in `PaymentView`.
    @AccessibilityFocusState private var confirmFocused: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s4) {
                Text(L10n.subscriptionMethodApplePay.string)
                    .font(.sfTitleM)
                    .accessibilityAddTraits(.isHeader)
                Text(L10n.subscriptionDemoNotice.string)
                    .foregroundStyle(ColorTokens.textSecondary)
                if showingFaceID {
                    Text(L10n.subscriptionDemoFaceID.string)
                        .font(.sfBodyEmph)
                    SFPrimaryButton(title: L10n.subscriptionDemoConfirm.string, action: { onResult(.confirmed) })
                        .accessibilityFocused($confirmFocused)
                        .accessibilityHint(L10n.subscriptionDemoNotice.string)
                    Button(L10n.subscriptionDemoFail.string) { onResult(.failed(.cardDeclined)) }
                    Button(L10n.subscriptionDemoPending.string) { onResult(.pending) }
                } else {
                    Text(amount)
                        .font(.sfBodyEmph)
                    SFPrimaryButton(title: L10n.subscriptionDemoFaceID.string, action: {
                        showingFaceID = true
                        confirmFocused = true
                    })
                }
                Button(L10n.commonCancel.string) { onResult(.cancelled) }
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
        }
        .background(ColorTokens.surface)
    }
}
