import SwiftUI

struct SimulatedCardEntryView: View {
    let payTitle: String
    let onResult: (PaymentViewModel.DemoResult) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s4) {
            Text(L10n.subscriptionDemoCardEntry.string)
                .font(.sfTitleM)
                .accessibilityAddTraits(.isHeader)
            Label(L10n.subscriptionCardEnding.string("4242"), systemImage: PaymentMethod.card.symbolName)
                .font(.sfBodyEmph)
                .padding(Spacing.s4)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
            Text(L10n.subscriptionDemoCardNote.string)
                .foregroundStyle(ColorTokens.textSecondary)
            SFPrimaryButton(title: payTitle) { onResult(.confirmed) }
                .accessibilityHint(L10n.subscriptionDemoNotice.string)
            Button(L10n.subscriptionDemoFail.string) { onResult(.failed(.cardDeclined)) }
            Button(L10n.subscriptionDemoPending.string) { onResult(.pending) }
            Button(L10n.commonCancel.string) { onResult(.cancelled) }
        }
    }
}
