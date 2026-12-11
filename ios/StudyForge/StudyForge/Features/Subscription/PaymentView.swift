//
//  PaymentView.swift
//  StudyForge
//
//  L04 / L07 / L08 / L09 — `121_Payment_Method_Select`, `124_Payment_Processing`,
//  `125_Payment_Success_Receipt` and `126_Payment_Failed_Retry` (docs/03 §L).
//
//  WHY THE BACK BUTTON IS HIDDEN MID-TRANSACTION
//  ---------------------------------------------
//  L07's copy says "don't close the app" because a charge may be in flight. An enabled
//  back button invites exactly that gesture, so it is disabled while processing AND while a
//  receipt is on screen — the only ways out are the button the design provides.
//

import SwiftUI

struct PaymentView: View {

    let container: AppContainer

    /// Called when the flow is finished, so the whole checkout stack can be popped rather
    /// than leaving the order summary behind a completed purchase.
    let onFinish: () -> Void

    /// Where a confirmed purchase announces itself (F13).
    ///
    /// Defaults to the do-nothing publisher, so a preview or a test can build this screen before
    /// the hub is injected. It is deliberately NOT `container.refreshAIEntitlement()`: the screen
    /// publishes that the entitlement may have changed and the composition root decides what that
    /// means, which is what keeps Payments free of AI implementation detail.
    let entitlementChanges: any EntitlementChangePublishing

    @State private var demoMethod: PaymentMethod?
    @State private var showingApplePay = false
    @State private var didFinish = false
    @State private var checkoutTask: Task<Void, Never>?
    @State private var viewModel: PaymentViewModel

    init(
        container: AppContainer,
        order: Order,
        onFinish: @escaping () -> Void = {},
        entitlementChanges: (any EntitlementChangePublishing)? = nil
    ) {
        self.container = container
        self.onFinish = onFinish
        self.entitlementChanges = entitlementChanges ?? NoEntitlementChanges()
        _viewModel = State(initialValue: PaymentViewModel(order: order, gateway: container.payments))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {
                if let error = viewModel.error {
                    SFErrorBanner(error: error)
                }

                if viewModel.isSimulated {
                    Text(L10n.subscriptionDemoNotice.string)
                        .font(.sfSubhead)
                        .foregroundStyle(ColorTokens.textSecondary)
                }

                switch viewModel.phase {
                case .choosing:
                    if let demoMethod {
                        demoEntry(demoMethod)
                    } else {
                        choosing
                    }
                case .processing:
                    processing
                    if viewModel.isSimulated {
                        Button(L10n.commonCancel.string) { checkoutTask?.cancel() }
                    }
                case .pending:
                    Text(L10n.subscriptionDemoPendingStatus.string)
                    SFPrimaryButton(title: viewModel.otherMethodTitle, action: viewModel.chooseAnotherMethod)
                case .cancelled:
                    Text(L10n.subscriptionDemoCancelled.string)
                    SFPrimaryButton(title: viewModel.otherMethodTitle, action: viewModel.chooseAnotherMethod)
                case .succeeded(_, let subscription):
                    success(subscription: subscription)
                case .failed(let reason):
                    failure(reason: reason)
                }
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .onChange(of: viewModel.phase) { _, _ in
            // Posted here rather than inside the view model: the announcement is a UI concern, and
            // the model stays a plain state machine that a test can drive without SwiftUI.
            if let announcement = viewModel.phaseAnnouncement {
                AccessibilityNotification.Announcement(announcement).post()
            }
        }
        .sheet(isPresented: $showingApplePay) {
            SimulatedApplePayView(
                amount: MoneyText.price(viewModel.order.totalFils),
                onResult: resolveDemo
            )
        }
        .onDisappear { checkoutTask?.cancel() }
        .onChange(of: container.session?.id) { _, _ in
            checkoutTask?.cancel()
        }
        .background(ColorTokens.surface)
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(viewModel.isProcessing || viewModel.receipt != nil)
        // A charge the gateway CONFIRMED changes what the account owns, so the AI ceiling is
        // re-read before the next generation rather than at the next launch (F13). Keyed on the
        // receipt's id so a retry that produces a second receipt re-runs it, and guarded so the
        // initial, receipt-less appearance does nothing.
        .task(id: viewModel.receipt?.id) {
            guard let receipt = viewModel.receipt else { return }
            // Runs once per receipt, which is why this — and only this — is where a purchase
            // announces itself. `PaywallView.completePurchase` must NOT publish too: that would be
            // a second event for the same purchase, deduplicated only by luck of ordering.
            //
            // The direct refresh stays until the hub path is verified for purchase AND restore;
            // removing it while the hub is still unwired would silently stop refreshing the ceiling.
            await container.refreshAIEntitlement()
            await entitlementChanges.publish(
                EntitlementChange(accountId: receipt.uid, reason: .purchase, token: receipt.id)
            )
        }
    }

    private func continueCheckout() {
        guard checkoutTask == nil, !viewModel.isProcessing else { return }
        viewModel.chooseAnotherMethod()
        guard viewModel.isSimulated else {
            startPayment()
            return
        }
        if viewModel.method == .applePay {
            showingApplePay = true
        } else {
            demoMethod = viewModel.method
        }
    }

    @ViewBuilder
    private func demoEntry(_ method: PaymentMethod) -> some View {
        switch method {
        case .card:
            SimulatedCardEntryView(
                payTitle: L10n.subscriptionDemoPay.string(MoneyText.price(viewModel.order.totalFils)),
                onResult: resolveDemo
            )
        case .benefitPay:
            SimulatedPaymentRedirectView(methodName: viewModel.methodName(method), onResult: resolveDemo)
        case .applePay, .knet:
            EmptyView()
        }
    }

    private func resolveDemo(_ result: PaymentViewModel.DemoResult) {
        demoMethod = nil
        showingApplePay = false
        startPayment(simulating: result)
    }

    private func startPayment(simulating result: PaymentViewModel.DemoResult = .confirmed) {
        guard checkoutTask == nil, container.session?.id == viewModel.order.uid else { return }
        checkoutTask = Task {
            defer { checkoutTask = nil }
            await viewModel.pay(simulating: result)
        }
    }

    // MARK: L04 — method select

    private var choosing: some View {
        VStack(alignment: .leading, spacing: Spacing.s5) {
            Text(viewModel.methodTitle)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)

            VStack(spacing: Spacing.s3) {
                ForEach(viewModel.methods, id: \.self) { method in
                    methodRow(method)
                }
            }

            if viewModel.method.isRedirect {
                Text(viewModel.redirectNote)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            SFPrimaryButton(
                title: viewModel.isSimulated ? L10n.commonContinue.string : viewModel.payTitle,
                action: continueCheckout
            )

            Text(viewModel.secureNote)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func methodRow(_ method: PaymentMethod) -> some View {
        let isSelected = viewModel.method == method

        return Button {
            viewModel.method = method
        } label: {
            HStack(spacing: Spacing.s3) {
                Image(systemName: method.symbolName)
                    .font(.sfTitleS)
                    .foregroundStyle(isSelected ? ColorTokens.primary : ColorTokens.textTertiary)
                    .accessibilityHidden(true)

                Text(viewModel.methodName(method))
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)

                Spacer(minLength: 0)

                Image(systemName: isSelected ? "largecircle.fill.circle" : "circle")
                    .foregroundStyle(isSelected ? ColorTokens.primary : ColorTokens.textTertiary)
                    .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Spacing.s4)
            .frame(minHeight: Layout.minTouchTarget)
            .background(
                isSelected ? ColorTokens.primaryContainer : ColorTokens.surfaceVariant,
                in: .rect(cornerRadius: Radius.l)
            )
            .overlay {
                RoundedRectangle(cornerRadius: Radius.l)
                    .strokeBorder(
                        isSelected ? ColorTokens.primary : ColorTokens.outline,
                        lineWidth: isSelected ? 1.5 : 1
                    )
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }

    // MARK: L07 — processing

    private var processing: some View {
        VStack(alignment: .leading, spacing: Spacing.s4) {
            HStack(spacing: Spacing.s3) {
                ProgressView()
                Text(viewModel.isSimulated && viewModel.method == .applePay
                         ? L10n.subscriptionDemoVerifying.string : viewModel.processingTitle)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
            }

            Text(viewModel.processingNote)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)

            Text(viewModel.neverDoubleTitle)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textTertiary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
        .accessibilityElement(children: .combine)
    }

    // MARK: L08 — success receipt

    private func success(subscription: Subscription) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s5) {
            Label {
                Text(viewModel.successTitle).font(.sfTitleM)
            } icon: {
                Image(systemName: "checkmark.circle.fill")
            }
            // The `success` FILL hue is 2.5:1 on white, so it is not text-safe; the title uses the
            // darkened `successText` (5.5:1), which carries the checkmark at an accessible contrast too.
            .foregroundStyle(ColorTokens.successText)

            Text(viewModel.successBody)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            if let receipt = viewModel.receipt {
                VStack(alignment: .leading, spacing: Spacing.s3) {
                    Text(viewModel.receiptTitle)
                        .font(.sfSubhead)
                        .foregroundStyle(ColorTokens.textSecondary)

                    ForEach(viewModel.receiptRows(receipt)) { row in
                        SFDetailRow(row: row)
                    }
                }
                .padding(Spacing.s4)
                .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
            }

            VStack(alignment: .leading, spacing: Spacing.s3) {
                Text(viewModel.unlockedTitle)
                    .font(.sfSubhead)
                    .foregroundStyle(ColorTokens.textSecondary)

                ForEach(viewModel.unlockedRows(subscription.plan)) { row in
                    SFDetailRow(row: row)
                }
            }
            .padding(Spacing.s4)
            .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))

            SFPrimaryButton(title: viewModel.doneTitle, isEnabled: !didFinish) {
                guard !didFinish, container.session?.id == viewModel.order.uid else { return }
                didFinish = true
                onFinish()
            }
        }
    }

    // MARK: L09 — failure

    private func failure(reason: PaymentFailureReason) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s5) {
            SFErrorBanner(error: reason.asAppError)

            if viewModel.isSimulated || viewModel.canRetrySameMethod {
                SFPrimaryButton(
                    title: viewModel.retryTitle,
                    action: continueCheckout
                )
            }

            Button(viewModel.otherMethodTitle) { viewModel.chooseAnotherMethod() }
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.primary)
                .frame(minHeight: Layout.minTouchTarget, alignment: .leading)
        }
    }
}

// MARK: - Previews

#Preview("L04 Payment method") {
    NavigationStack {
        PaymentView(
            container: .previewing(),
            order: Order(
                uid: "uid_preview",
                plan: .plus,
                term: .annual,
                subtotalFils: 17_273,
                discountFils: 0,
                vatFils: 1_727,
                totalFils: 19_000,
                currency: MoneyCurrency.bhd,
                promoCode: nil
            )
        )
    }
}
