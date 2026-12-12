import SwiftUI

struct SimulatedPaymentRedirectView: View {
    let methodName: String
    let onResult: (PaymentViewModel.DemoResult) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s4) {
            Text(L10n.subscriptionDemoRedirect.string(methodName))
                .font(.sfTitleM)
                .accessibilityAddTraits(.isHeader)
            Text(L10n.subscriptionDemoNotice.string)
                .foregroundStyle(ColorTokens.textSecondary)
            SFPrimaryButton(title: L10n.subscriptionDemoConfirm.string, action: { onResult(.confirmed) })
                .accessibilityHint(L10n.subscriptionDemoNotice.string)
            Button(L10n.subscriptionDemoPending.string) { onResult(.pending) }
            Button(L10n.subscriptionDemoTimeout.string) { onResult(.failed(.threeDSecureTimeout)) }
            Button(L10n.commonCancel.string) { onResult(.cancelled) }
        }
    }
}
