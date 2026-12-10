import SwiftUI

struct SimulatedApplePayView: View {
    let amount: String
    let onResult: (PaymentViewModel.DemoResult) -> Void

    @State private var showingFaceID = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s4) {
                Text(L10n.subscriptionMethodApplePay.string)
                    .font(.sfTitleM)
                Text(L10n.subscriptionDemoNotice.string)
                    .foregroundStyle(ColorTokens.textSecondary)
                if showingFaceID {
                    Text(L10n.subscriptionDemoFaceID.string)
                        .font(.sfBodyEmph)
                    SFPrimaryButton(title: L10n.subscriptionDemoConfirm.string, action: { onResult(.confirmed) })
                    Button(L10n.subscriptionDemoFail.string) { onResult(.failed(.cardDeclined)) }
                    Button(L10n.subscriptionDemoPending.string) { onResult(.pending) }
                } else {
                    Text(amount)
                        .font(.sfBodyEmph)
                    SFPrimaryButton(title: L10n.subscriptionDemoFaceID.string, action: { showingFaceID = true })
                }
                Button(L10n.commonCancel.string) { onResult(.cancelled) }
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
        }
        .background(ColorTokens.surface)
    }
}
