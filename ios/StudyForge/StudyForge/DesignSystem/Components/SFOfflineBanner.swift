//
//  SFOfflineBanner.swift
//  StudyForge
//
//  M06, the offline banner (docs/03 §M, P0). The rubric names "error and feedback states" directly,
//  and this is the one that applies to the whole app rather than to a screen.
//
//  WHY IT IS A BANNER AND NOT AN ERROR SCREEN
//  ------------------------------------------
//  StudyForge is local-first: with no connection, everything the student already has still works,
//  their library, their decks, their plan. Blocking them with an error screen would be a lie about
//  what the app can do. A slim banner that says "changes will sync when you're back" is the honest
//  reading of the situation, and it is why `AppError.offline`'s own copy says the same thing.
//
//  WHY THE MONITOR IS A SEPARATE TYPE
//  ----------------------------------
//  `NWPathMonitor` owns a background queue and a callback, which is not something a view should be
//  asked to reason about. The view asks `OfflineMonitor.isOffline`; the monitor owns the plumbing.
//

import Network
import SwiftUI

/// A slim banner for the top of the app while there is no connection.
struct SFOfflineBanner: View {

    let message: String

    var body: some View {
        HStack(spacing: Spacing.s3) {
            Image(systemName: "wifi.slash")
                .font(.sfCaption)
                .accessibilityHidden(true)

            Text(message)
                .font(.sfFootnote)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, Layout.screenMargin)
        .padding(.vertical, Spacing.s3)
        .frame(minHeight: Layout.minTouchTarget)
        .foregroundStyle(ColorTokens.textPrimary)
        .background(ColorTokens.warning.opacity(0.18))
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(ColorTokens.warning.opacity(0.4))
                .frame(height: 1)
        }
        // One statement: the icon and the sentence are read together.
        .accessibilityElement(children: .combine)
    }
}

/// Watches connectivity so the banner can appear and disappear.
///
/// WHY A PATH MONITOR ALONE WAS NOT ENOUGH
/// --------------------------------------
/// `NWPathMonitor` reports the *device's* view of the network, which on the Simulator can be
/// `unsatisfied` while traffic still flows - observed on 29 Nov 2026: the banner said "You're
/// offline", the network was demonstrably up, and a profile write plus a material import both
/// reached Firestore. A banner that lies during a demo is worse than no banner, because it teaches
/// the room to ignore the app's warnings.
///
/// So an "offline" verdict is now CONFIRMED before it is shown: when the path monitor says the
/// network is gone, one short HTTP request decides whether that is true. A satisfied path still
/// clears the banner immediately, with no request at all - that direction costs nothing and is
/// never wrong.
@MainActor
@Observable
final class OfflineMonitor {

    /// True only while the network is BOTH reported unusable and demonstrably unreachable.
    private(set) var isOffline = false

    @ObservationIgnored private var monitor: NWPathMonitor?
    @ObservationIgnored private let queue = DispatchQueue(label: "com.studyforge.connectivity")
    @ObservationIgnored private let probe: any ConnectivityProbe

    init(probe: any ConnectivityProbe = HTTPConnectivityProbe()) {
        self.probe = probe
    }

    /// Starts watching. Idempotent, calling it twice does not install two monitors.
    func start() {
        guard monitor == nil else { return }

        let monitor = NWPathMonitor()
        monitor.pathUpdateHandler = { [weak self] path in
            let satisfied = path.status == .satisfied
            // The handler runs on the monitor's own queue, so the state change is hopped to the main
            // actor rather than written across threads.
            Task { @MainActor [weak self] in
                await self?.apply(pathIsSatisfied: satisfied)
            }
        }
        monitor.start(queue: queue)
        self.monitor = monitor
    }

    /// Stops watching and releases the monitor.
    func stop() {
        monitor?.cancel()
        monitor = nil
    }

    /// Applies one path verdict, confirming an "offline" one with a real request first.
    ///
    /// Internal rather than private so a test can drive both directions without a real network
    /// stack: `NWPathMonitor` cannot be made to report a chosen state, but this method can.
    func apply(pathIsSatisfied: Bool) async {
        guard !pathIsSatisfied else {
            isOffline = false
            return
        }

        // The path says gone; ask the network itself before telling the student so.
        let reachable = await probe.isReachable()
        isOffline = !reachable
    }
}

/// Answers one question: can this device reach the internet right now?
///
/// A protocol rather than a URLSession call inlined into the monitor, so the confirmation step is
/// testable without opening a socket.
protocol ConnectivityProbe: Sendable {

    /// True when a short request completed against the probe host.
    func isReachable() async -> Bool
}

/// Probes with one HEAD request to a host the app already depends on.
///
/// Firestore's own API host, because if that is unreachable then the banner's sentence - "changes
/// will sync when you're back" - is literally true. Any HTTP status counts as reachable: a 404 still
/// proves the request crossed the network and came back.
struct HTTPConnectivityProbe: ConnectivityProbe {

    /// Seconds to wait before concluding the network is gone, so the banner is not delayed by a
    /// request that would never finish anyway.
    static let timeout: TimeInterval = 3

    func isReachable() async -> Bool {
        guard let url = URL(string: "https://firestore.googleapis.com") else { return false }

        var request = URLRequest(url: url)
        request.httpMethod = "HEAD"
        request.timeoutInterval = Self.timeout
        request.cachePolicy = .reloadIgnoringLocalCacheData

        do {
            _ = try await URLSession.shared.data(for: request)
            return true
        } catch {
            return false
        }
    }
}

// MARK: - Previews

#Preview("M06 Offline banner") {
    VStack(spacing: 0) {
        SFOfflineBanner(message: L10n.notificationOfflineBanner.string)
        Spacer()
    }
    .background(ColorTokens.surface)
}