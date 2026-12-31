//
//  KeyboardClearance.swift
//  StudyForge
//
//  F09 — a keyboard observer, and the composer's bottom clearance that follows it.
//
//  WHY FOCUS IS THE WRONG SIGNAL
//  ----------------------------
//  `@FocusState` says a field is the first responder. It does NOT say a software keyboard is on screen:
//  with a hardware keyboard attached — the simulator's "I/O ▸ Keyboard ▸ Connect Hardware Keyboard", and
//  every iPad with a case — tapping the field focuses it and NO keyboard appears. The composer's
//  clearance was keyed on focus, so tapping the field REMOVED the tab-bar clearance with nothing there
//  to replace it, and the composer dropped under the floating bar. Losing focus mid-typing did the same
//  in reverse. This observes the keyboard itself, and answers one question: is a keyboard really up?
//
//  WHERE THE PATTERN COMES FROM
//  ---------------------------
//  There is no `NotificationCenter` observer anywhere else in the repo to copy (`Core/Notifications/`
//  observes `UNUserNotificationCenter`, a different API). The nearest thing, and the shape followed
//  here, is `OfflineMonitor` (`DesignSystem/Components/SFOfflineBanner.swift`) — the app's one other
//  observer of a system source: an `@Observable @MainActor final class` that owns its subscription,
//  keeps the plumbing `@ObservationIgnored`, HOPS back to the main actor from a callback that arrives
//  on another queue, and unsubscribes on `stop()`.
//

import SwiftUI
import UIKit

/// Observes the real keyboard and reports whether it is on screen.
@MainActor
@Observable
final class KeyboardObserver {

    /// True while a keyboard that is genuinely on screen is up.
    private(set) var isVisible = false

    /// The notification subscriptions, kept so `stop()` can remove them.
    @ObservationIgnored private var tokens: [any NSObjectProtocol] = []

    /// Starts observing. Idempotent: calling it twice does not install two subscriptions.
    func start() {
        guard tokens.isEmpty else { return }

        let centre = NotificationCenter.default
        let names: [Notification.Name] = [
            UIResponder.keyboardWillChangeFrameNotification,
            UIResponder.keyboardWillHideNotification,
        ]

        for name in names {
            // `queue: .main` puts the closure on the main QUEUE, which is not the main ACTOR — the hop
            // below is therefore explicit, exactly as `OfflineMonitor` hops from the path monitor's
            // queue. Only `frame` and `hidden` cross it, and both are values.
            let token = centre.addObserver(forName: name, object: nil, queue: .main) { [weak self] note in
                let frame = (note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?
                    .cgRectValue
                let hidden = note.name == UIResponder.keyboardWillHideNotification

                Task { @MainActor [weak self] in
                    self?.apply(frame: frame, hidden: hidden)
                }
            }
            tokens.append(token)
        }
    }

    /// Removes the subscriptions. Safe to call when nothing is subscribed.
    func stop() {
        let centre = NotificationCenter.default
        for token in tokens { centre.removeObserver(token) }
        tokens.removeAll()
        isVisible = false
    }

    /// Records the answer for one event. A hide, or an event with no frame, is never "visible".
    private func apply(frame: CGRect?, hidden: Bool) {
        guard !hidden, let frame else {
            isVisible = false
            return
        }
        isVisible = Self.isKeyboardVisible(endFrame: frame, screenHeight: Self.screenHeight)
    }

    // MARK: The rule

    /// How much of a keyboard must be on screen to count. Clear of a hidden keyboard (nothing), of an
    /// accessory bar (~44 pt) and of the sliver a dismissal leaves, and far below a real keyboard
    /// (>250 pt on every phone).
    nonisolated static let minimumVisibleHeight: CGFloat = 100

    /// Whether a keyboard frame is actually ON SCREEN.
    ///
    /// A PURE function of the frame and the screen height, so the rule can be tested with no keyboard,
    /// no window and no running app. `nonisolated` for the same reason `SFMonogram.initials(from:)` is:
    /// a method on a main-actor type inherits that isolation, and its closures with it, which makes it
    /// uncallable from a plain test.
    ///
    /// Two cases it has to get right, and both arrive as a frame rather than as nothing: a HARDWARE
    /// keyboard, whose frame sits BELOW the screen, and an accessory bar, a real ~44 pt frame.
    nonisolated static func isKeyboardVisible(endFrame: CGRect, screenHeight: CGFloat) -> Bool {
        guard screenHeight > 0, endFrame.height > 0 else { return false }

        // The part of the keyboard INSIDE the screen: from its top edge down to the screen's bottom.
        let top = min(endFrame.minY, screenHeight)
        let bottom = min(endFrame.maxY, screenHeight)
        return (bottom - top) > minimumVisibleHeight
    }

    /// The height the frame is measured against, from the active window scene.
    ///
    /// From the SCENE rather than `UIScreen.main`, which iOS 16 deprecated — the same value without the
    /// warning. A device with no foreground scene answers 0, and the rule above then answers "not
    /// visible", the safe direction: no clearance change for a screen nobody can see.
    private static var screenHeight: CGFloat {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let scene = scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
        return scene?.screen.bounds.height ?? 0
    }
}

// MARK: - The clearance

/// The composer's bottom clearance, from the real keyboard.
///
/// While a keyboard is ON SCREEN the system already insets the bottom for it, so the bar must add
/// NOTHING — adding the tab-bar clearance as well is the double gap this avoids. While it is not, the
/// bar has to clear the floating tab bar itself, because `SFTabBar` is a `safeAreaInset` on the shell's
/// `TabView` and that inset does not reach a screen PUSHED inside a tab.
private struct ComposerBottomClearance: ViewModifier {

    let isKeyboardVisible: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .padding(.bottom, isKeyboardVisible ? 0 : GroupLayout.tabBarClearance)
            .animation(
                Motion.respecting(Motion.quick, reduceMotion: reduceMotion),
                value: isKeyboardVisible
            )
    }
}

/// Owns one `KeyboardObserver` for the lifetime of the view it is applied to.
private struct ComposerClearanceModifier: ViewModifier {

    /// Created with the view and torn down with it — the same `@State` ownership `RootView` gives its
    /// `OfflineMonitor`.
    @State private var keyboard = KeyboardObserver()

    func body(content: Content) -> some View {
        content
            .modifier(ComposerBottomClearance(isKeyboardVisible: keyboard.isVisible))
            // Synchronous main-actor closures, so there is no task to cancel and no token to forget:
            // the screen leaving the hierarchy is exactly when the subscription should end.
            .onAppear { keyboard.start() }
            .onDisappear { keyboard.stop() }
    }
}

extension View {

    /// Follows the REAL keyboard for the composer's bottom clearance.
    func composerBottomClearance() -> some View {
        modifier(ComposerClearanceModifier())
    }
}
