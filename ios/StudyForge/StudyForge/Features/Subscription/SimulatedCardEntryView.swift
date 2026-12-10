import SwiftUI

struct SimulatedCardEntryView: View {
    let payTitle: String
    let onPay: () -> Void
    let onCancel: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s4) {
            Text(L10n.subscriptionDemoCardEntry.string)
                .font(.sfTitleM)
            Label(L10n.subscriptionCardEnding.string("4242"), systemImage: PaymentMethod.card.symbolName)
                .font(.sfBodyEmph)
                .padding(Spacing.s4)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
            Text(L10n.subscriptionDemoCardNote.string)
                .foregroundStyle(ColorTokens.textSecondary)
            SFPrimaryButton(title: payTitle, action: onPay)
            Button(L10n.commonCancel.string, action: onCancel)
        }
    }
}
