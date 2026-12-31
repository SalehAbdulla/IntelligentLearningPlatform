//
//  ReceiptEmail.swift
//  StudyForge
//
//  F13 — a branded StudyForge receipt the student can send to their own inbox.
//
//  The app has no mail server, so the student presses Send. "Sent" is only said when the
//  system mail composer reports that it sent the message.
//

import MessageUI
import SwiftUI
import UIKit

struct ReceiptMessage {
    let receipt: PaymentRecord
    let name: String

    var subject: String { L10n.receiptEmailSubject.string(receipt.tapChargeId) }

    var html: String {
        var method = receipt.method == .card ? L10n.subscriptionMethodCard.string : receipt.method.rawValue
        if let last4 = receipt.last4 {
            method += " " + L10n.subscriptionCardEnding.string(last4)
        }

        // SUBTOTAL AND VAT COME FROM THE FULL TOTAL. Subtotal + VAT must equal the figure this receipt
        // calls the total, and once the wallet has paid part of the period the card charge is no longer
        // that figure — so the split is taken from `fullTotalFils`, with the same VAT arithmetic the
        // gateway used.
        var rows: [(String, String)] = [
            (L10n.receiptPlan.string, receipt.plan.displayName),
            (L10n.subscriptionReceiptReference.string, receipt.tapChargeId),
            (L10n.subscriptionReceiptDate.string, receipt.paidAt.formatted(date: .long, time: .shortened)),
            (L10n.subscriptionReceiptMethod.string, method),
            (L10n.receiptSubtotal.string, MoneyText.price(receipt.fullSubtotalFils)),
            (L10n.receiptVat.string, MoneyText.price(receipt.fullVatFils)),
        ]

        // The same two amounts the in-app receipt states: what credit covered — only when it covered
        // something — and what the card was charged. Without them a wallet-covered order reads as free.
        if receipt.walletFils > 0 {
            rows.append((L10n.subscriptionReceiptWallet.string, MoneyText.price(receipt.walletFils)))
        }
        rows.append((L10n.subscriptionReceiptChargedNow.string, MoneyText.price(receipt.amountFils)))

        let table = rows
            .map { label, value in
                "<tr><td style='padding:10px 0;color:#475569;border-bottom:1px solid #E2E8F0'>\(escaped(label))</td>"
                    + "<td style='padding:10px 0;text-align:right;border-bottom:1px solid #E2E8F0'>\(escaped(value))</td></tr>"
            }
            .joined()

        return """
        <html><body style="margin:0;padding:24px;font-family:-apple-system,Helvetica,Arial,sans-serif;color:#0F172A;background:#FFFFFF">
        <div style="max-width:520px;margin:0 auto;border:1px solid #E2E8F0;border-radius:16px;overflow:hidden">
          <div style="background:#0062CC;color:#FFFFFF;padding:24px">
            <div style="font-size:26px;font-weight:700">StudyForge</div>
            <div style="font-size:15px">\(escaped(L10n.receiptHeading.string))</div>
          </div>
          <div style="padding:24px">
            <p>\(escaped(L10n.receiptGreeting.string(name)))</p>
            <p>\(escaped(L10n.receiptThanks.string(receipt.plan.displayName)))</p>
            <table style="width:100%;border-collapse:collapse;font-size:14px">\(table)
              <tr><td style="padding:14px 0;font-weight:700">\(escaped(L10n.receiptTotal.string))</td>
              <td style="padding:14px 0;text-align:right;font-weight:700;font-size:20px;color:#0062CC">\(escaped(MoneyText.price(receipt.fullTotalFils)))</td></tr>
            </table>
            <p style="font-size:12px;color:#64748B">\(escaped(L10n.receiptFooter.string))</p>
          </div>
        </div>
        </body></html>
        """
    }

    private func escaped(_ text: String) -> String {
        text.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
    }

    /// The same layout as a PDF, for mail apps other than Apple Mail.
    ///
    /// WHY A SHORT RECEIPT CAME OUT TWO PAGES, THE SECOND BLANK
    /// ------------------------------------------------------
    /// Two things here were wrong, and together they produced the phantom page:
    ///
    /// 1. `numberOfPages` was read before `prepare(forDrawingPages:)`. That property is only the
    ///    laid-out page count once the renderer has prepared its formatters; before that the
    ///    content has not been paginated at all.
    /// 2. The pages were measured against `printableRect` — the paper inset by 24 — but drawn into
    ///    the PAPER rect. A page measured for 547×794 and drawn into 595×842 leaves the last
    ///    measured page nothing to cover, so it comes out empty.
    ///
    /// So: prepare first, read the count once, and draw each page into the rect it was measured
    /// against. A receipt that genuinely needs two pages still gets both — the count comes from
    /// the renderer, never from a constant.
    @MainActor
    func pdfFile() -> URL? {
        let paper = CGRect(x: 0, y: 0, width: 595, height: 842)
        let printable = paper.insetBy(dx: 24, dy: 24)

        let renderer = UIPrintPageRenderer()
        renderer.addPrintFormatter(UIMarkupTextPrintFormatter(markupText: html), startingAtPageAt: 0)
        renderer.setValue(NSValue(cgRect: paper), forKey: "paperRect")
        renderer.setValue(NSValue(cgRect: printable), forKey: "printableRect")

        // Lay the formatter out before asking how many pages it needs.
        renderer.prepare(forDrawingPages: NSRange(location: 0, length: 0))
        let pageCount = max(renderer.numberOfPages, 1)

        let data = UIGraphicsPDFRenderer(bounds: paper).pdfData { context in
            for index in 0..<pageCount {
                context.beginPage()
                // The rect it measured against, so page N holds exactly page N's content.
                renderer.drawPage(at: index, in: printable)
            }
        }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("StudyForge-receipt.pdf")
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }
}

struct EmailReceiptButton: View {

    let receipt: PaymentRecord
    let name: String
    let email: String

    @State private var showsComposer = false
    @State private var sharedFile: SharedReceipt?
    @State private var status: String?

    init(receipt: PaymentRecord, name: String, email: String) {
        self.receipt = receipt
        self.name = name
        self.email = email
    }

    private var message: ReceiptMessage { ReceiptMessage(receipt: receipt, name: name) }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Button {
                if MFMailComposeViewController.canSendMail() {
                    showsComposer = true
                } else if let url = message.pdfFile() {
                    status = L10n.receiptEmailShare.string
                    sharedFile = SharedReceipt(url: url)
                }
            } label: {
                Label(L10n.receiptEmailButton.string, systemImage: "envelope.fill")
                    .font(.sfBodyEmph)
                    .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget)
            }
            .buttonStyle(.bordered)
            .tint(ColorTokens.primary)

            Text(status ?? L10n.receiptEmailHint.string)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .sheet(isPresented: $showsComposer) {
            ReceiptMailComposer(recipient: email, subject: message.subject, html: message.html) { sent in
                if sent { status = L10n.receiptEmailSent.string(email) }
                showsComposer = false
            }
        }
        .sheet(item: $sharedFile) { file in
            ReceiptShareSheet(url: file.url)
        }
    }
}

private struct SharedReceipt: Identifiable {
    let url: URL
    var id: String { url.path }
}

private struct ReceiptMailComposer: UIViewControllerRepresentable {

    let recipient: String
    let subject: String
    let html: String
    let onFinish: (Bool) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onFinish: onFinish) }

    func makeUIViewController(context: Context) -> MFMailComposeViewController {
        let controller = MFMailComposeViewController()
        controller.mailComposeDelegate = context.coordinator
        controller.setToRecipients([recipient])
        controller.setSubject(subject)
        controller.setMessageBody(html, isHTML: true)
        return controller
    }

    func updateUIViewController(_ controller: MFMailComposeViewController, context: Context) {}

    @MainActor
    final class Coordinator: NSObject, MFMailComposeViewControllerDelegate {
        private let onFinish: (Bool) -> Void

        init(onFinish: @escaping (Bool) -> Void) {
            self.onFinish = onFinish
        }

        nonisolated func mailComposeController(
            _ controller: MFMailComposeViewController,
            didFinishWith result: MFMailComposeResult,
            error: Error?
        ) {
            let sent = result == .sent
            Task { @MainActor in
                self.onFinish(sent)
            }
        }
    }
}

private struct ReceiptShareSheet: UIViewControllerRepresentable {

    let url: URL

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [url], applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
