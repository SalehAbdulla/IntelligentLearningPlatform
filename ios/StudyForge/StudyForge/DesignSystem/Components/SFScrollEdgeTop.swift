//
//  SFScrollEdgeTop.swift
//  StudyForge
//
//  The top scroll-edge treatment (step 1 of the Home/UI pass): nothing should scroll UNDER the
//  clock and status icons without something behind it.
//
//  WHY THE SHELL APPLIES IT AND NOT EACH SCREEN
//  --------------------------------------------
//  Home was the screen that collided: its navigation bar is hidden (`.toolbar(.hidden)`), so it
//  has no system bar providing a blur while the content rolls up to the top edge, and the date
//  line and the "Start your streak" chip were drawn over the clock. The other roots sit in a
//  `NavigationStack` with a nav bar, but if they are ever given a hidden bar — or a scroll view
//  that reaches under the bar — they would collide the same way. So the treatment is one
//  modifier the shared shell puts on every root: not a per-screen patch.
//
//  IT IS TWO LAYERS, AND BOTH MATTER
//  --------------------------------
//   · `.scrollEdgeEffectStyle(.soft, for: .top)` — the OS's own edge effect, where it applies: a
//     soft fade at the scroll view's top edge that tracks the scroll.
//   · a pinned gradient + material layer under the status bar — height = the top safe-area inset
//     + 12 pt, `surface` clear at the bottom into `surface` at the top. This is what makes content
//     dissolve as it passes under the clock, on iOS 26 and anywhere the first layer is inert.
//
//  The layer is decorative and non-interactive (`allowsHitTesting(false)`), so it never swallows
//  a tap meant for the content beneath the status bar.
//

import SwiftUI

extension View {

    /// Protects the top edge from scrolling content colliding with the status bar.
    ///
    /// Applied once per root by `SignedInShellView`. The gradient is pinned to the top of the
    /// view and ignores the top safe area so it covers the status-bar region itself; the top
    /// padding is NOT added — `safeAreaInset` only reserves the status-bar height the system
    /// already reserves, the content still starts where it did.
    func sfTopScrollEdge() -> some View {
        self
            // The OS's soft edge effect at the top of the scroll content.
            .scrollEdgeEffectStyle(.soft, for: .top)
            // A pinned material + gradient layer behind the status bar: clear at its bottom,
            // the page surface at its top, height = the status-bar inset + 12 pt.
            .overlay(alignment: .top) {
                SFStatusBarFade()
            }
    }
}

/// The pinned layer: a gradient from `surface` (top) to clear (bottom) over the status-bar
/// region, with a thin material so the clock stays legible above bright content.
struct SFStatusBarFade: View {

    var body: some View {
        GeometryReader { proxy in
            let topInset = proxy.safeAreaInsets.top
            // Step 2: the fade is the top safe area + 28 pt — one gradient from the app
            // background at 0.95 to clear, with NO solid rectangle under the status bar. The
            // old `Rectangle().fill(.ultraThinMaterial)` slab was a hard-edged band at the
            // status-bar inset that read as a seam at rest (and at any scroll offset).
            let height = topInset + 28

            ZStack(alignment: .top) {
                // The fade itself.
                LinearGradient(
                    colors: [ColorTokens.background.opacity(0.95), ColorTokens.background.opacity(0)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: height)

                // A soft material, masked by the same gradient, so the clock still reads over
                // content without a visible edge (the mask has no hard boundary).
                Rectangle()
                    .fill(.ultraThinMaterial)
                    .mask(
                        LinearGradient(
                            colors: [.black.opacity(0.9), .clear],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(height: height)
            }
            .frame(maxWidth: .infinity, alignment: .top)
            .ignoresSafeArea(edges: .top)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
        // A GeometryReader has no intrinsic height: pin the layer to the top and let it size
        // itself from the safe-area inset only.
        .frame(height: 0, alignment: .top)
    }
}

// MARK: - Root screen title (no large title)

extension View {

    /// Gives a ROOT tab screen its name for VoiceOver (and the back-button label of anything it
    /// pushes) WITHOUT drawing a visible title in the navigation bar.
    ///
    /// WHY: the tab bar already names the screen (Library · Progress · Profile · Courses ·
    /// Review), so a large title is the same word twice and costs the first screen of content.
    /// But an empty `.navigationTitle("")` would leave the screen unnamed to VoiceOver and give
    /// pushed screens a blank back label — so the title IS set (`navigationTitle(name)`, inline)
    /// and the bar's centre slot is overridden with an empty, accessibility-hidden view: the
    /// title stays as the bar's accessible name, it is simply not painted. Toolbar items on the
    /// leading/trailing edges are untouched.
    func sfRootScreenTitle(_ name: String) -> some View {
        self
            .navigationTitle(name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Color.clear
                        .frame(width: 0, height: 0)
                        .accessibilityHidden(true)
                }
            }
    }

    /// The same, for a root screen that has NO toolbar actions: the navigation bar itself is
    /// hidden so the first content element sits directly under the status-bar fade (no empty
    /// 44 pt band where the large title used to be). The name is still set with
    /// `navigationTitle(name)` so a pushed screen's back button and VoiceOver keep the label.
    func sfRootScreenTitleHidden(_ name: String) -> some View {
        self
            .navigationTitle(name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.hidden, for: .navigationBar)
    }
}

// MARK: - Previews

/// A scrolled state: the ScrollView is scrolled down to row 12 on appear, so the content sits
/// under the status bar — the fade is visible over the clock. Uses the real `sfTopScrollEdge()`
/// modifier the shell applies to every root.
private struct ScrolledStatusBarFadePreview: View {
    var body: some View {
        ScrollViewReader { reader in
            ScrollView {
                VStack(spacing: Spacing.s3) {
                    ForEach(0..<30, id: \.self) { index in
                        RoundedRectangle(cornerRadius: Radius.l)
                            .fill(ColorTokens.surfaceVariant)
                            .frame(height: 64)
                            .overlay(alignment: .leading) {
                                Text("Row \(index)")
                                    .font(.sfBody)
                                    .foregroundStyle(ColorTokens.textPrimary)
                                    .padding(.leading, Spacing.s4)
                            }
                            .id(index)
                    }
                }
                .padding(Layout.screenMargin)
            }
            .onAppear { reader.scrollTo(12, anchor: .top) }
        }
        .background(ColorTokens.surface)
        .sfTopScrollEdge()
        .preferredColorScheme(.dark)
    }
}

#Preview("Status bar fade over scrolled content") {
    ScrolledStatusBarFadePreview()
}
