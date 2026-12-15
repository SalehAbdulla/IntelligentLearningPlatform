//
//  SFTabBar.swift
//  StudyForge
//
//  The student spine (docs/03 §5): Home · Library · Study · Progress · Profile.
//
//  WHY A CUSTOM BAR RATHER THAN A BARE `TabView`
//  ---------------------------------------------
//  `TabView` gives the right behaviour (one live `NavigationStack` per root, state kept
//  while you switch), but its chrome cannot be shaped. The design calls for a floating,
//  fully-rounded Liquid Glass bar (docs/19 P2-5: five zones, icon over label, active in
//  `primary`, inactive in a readable secondary), so `SignedInShellView` hides the system
//  tab bar and this view draws the chrome. Behaviour stays SwiftUI's; only the surface is
//  ours.
//
//  WHY THE INACTIVE TINT IS `textSecondary`, NOT `textTertiary`
//  ----------------------------------------------------------
//  The prototype uses `textTertiary`, and that value is documented as decorative only:
//  2.6:1 fails AA for the 12 pt labels and 3:1 for the icons (WCAG 1.4.11). A tab label
//  is text a student has to read, so the bar uses the secondary token, which clears AA on
//  both surfaces. The prototype's hierarchy is kept, active is still the loud one.
//
//  ACCESSIBILITY
//  -------------
//  · every zone is at least 44 pt tall and the full column is tappable, not just the glyph;
//  · selection is announced (`.isSelected`) as well as drawn;
//  · the moving highlight is a spring, and it becomes a cross-fade under Reduce Motion;
//  · labels are system text styles, so they scale with Dynamic Type and shape scripts;
//  · the bar is one `contain` group, so VoiceOver enters it as a set of tabs rather than
//    five unrelated buttons.
//

import SwiftUI

/// One root of the student spine, in the order the design draws it.
enum SFTab: String, CaseIterable, Identifiable, Hashable, Sendable {

    case home
    case library
    case study
    case progress
    case profile

    var id: String { rawValue }

    /// The short bar label. Five labels share one bar, so these are nouns, not titles.
    var title: String {
        switch self {
        case .home:     L10n.tabHome.string
        case .library:  L10n.tabLibrary.string
        case .study:    L10n.tabStudy.string
        case .progress: L10n.tabProgress.string
        case .profile:  L10n.tabProfile.string
        }
    }

    /// Outline symbol, matching the icons the prototype uses for each tab.
    var systemImage: String {
        switch self {
        case .home:     "house"
        case .library:  "books.vertical"
        case .study:    "sparkles"
        case .progress: "chart.bar"
        case .profile:  "person.crop.circle"
        }
    }

    /// Filled symbol for the selected tab, so selection is not colour-only (WCAG 1.4.1).
    var selectedSystemImage: String {
        switch self {
        case .home:     "house.fill"
        case .library:  "books.vertical.fill"
        case .study:    "sparkles"
        case .progress: "chart.bar.fill"
        case .profile:  "person.crop.circle.fill"
        }
    }
}

/// Reports the bar's measured height up to the shell.
///
/// The bar floats over page content, so a page cannot ask the layout how much space to leave —
/// nothing has told it the bar exists. Each page reserves exactly this many points instead,
/// which is why the number is measured rather than declared.
struct TabBarHeightPreferenceKey: PreferenceKey {
    static let defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

/// The floating Liquid Glass bar.
///
/// Presentation only: it reads and writes a selection binding and knows nothing about the
/// screens. `SignedInShellView` owns which root each tab shows.
struct SFTabBar: View {

    @Binding var selection: SFTab

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// At accessibility sizes five labels cannot share one bar without truncating to
    /// fragments. The icons stay, and so does every tab's `accessibilityLabel`, the bar
    /// becomes icon-only rather than illegible. This is the same trade the system tab bar
    /// makes when it stops drawing labels at those sizes.
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var showsLabels: Bool { !dynamicTypeSize.isAccessibilitySize }

    /// Drives the sliding highlight. One id, so the capsule travels between zones.
    @Namespace private var highlight

    /// A floating bar should not become a letterbox on iPad, so it caps its own width while
    /// the outer frame centres it.
    private let maxBarWidth: CGFloat = 520

    var body: some View {
        HStack(spacing: Spacing.s1) {
            ForEach(SFTab.allCases) { tab in
                tabButton(tab)
            }
        }
        .padding(Spacing.s1)
        .frame(maxWidth: maxBarWidth)
        // iOS 26's real material: translucent, refractive, and it samples the content
        // scrolling underneath rather than painting a flat grey over it.
        //
        // The neutral underlay is not decoration. Glass samples whatever is behind the view, so a
        // blue control scrolling past used to turn the whole capsule bright blue and drag the
        // labels' contrast with it. A near-opaque surface tone sits between the content and the
        // glass: the refraction still reads, the colour bleed does not (reported 10 Dec 2026).
        .background(ColorTokens.surface.opacity(0.72), in: .capsule)
        // The bar reports its own height so each page can reserve exactly that much. A guessed
        // constant is the bug this replaces: the bar floats over the content rather than
        // shortening it, so any number smaller than the bar leaves the bottom row unreachable
        // (reported twice, 10 Dec 2026). Measured, it also tracks Dynamic Type.
        .background {
            GeometryReader { proxy in
                Color.clear.preference(key: TabBarHeightPreferenceKey.self, value: proxy.size.height)
            }
        }
        .glassEffect(.regular, in: .capsule)
        .overlay {
            // A hairline of light along the top-left edge, the detail that makes glass read
            // as a physical surface rather than a blur. Decorative, so it is not announced.
            Capsule()
                .strokeBorder(
                    LinearGradient(
                        colors: [.white.opacity(0.55), .white.opacity(0.04)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.75
                )
                .allowsHitTesting(false)
        }
        .shadow(color: .black.opacity(0.16), radius: 22, y: 9)
        .padding(.horizontal, Layout.screenMargin)
        .padding(.bottom, Spacing.s2)
        .animation(
            Motion.respecting(Motion.standard, reduceMotion: reduceMotion),
            value: selection
        )
        .sensoryFeedback(.selection, trigger: selection)
        .accessibilityElement(children: .contain)
    }

    // MARK: Zones

    private func tabButton(_ tab: SFTab) -> some View {
        let isSelected = tab == selection

        return Button {
            // Re-selecting the current tab is a no-op on purpose. The design's bars are
            // deliberately inert on their own zone, and iOS does the same.
            guard !isSelected else { return }
            selection = tab
        } label: {
            VStack(spacing: 2) {
                Image(systemName: isSelected ? tab.selectedSystemImage : tab.systemImage)
                    .font(.system(.title3, weight: isSelected ? .semibold : .regular))
                    .frame(height: 22)

                if showsLabels {
                    Text(tab.title)
                        .font(.sfCaption.weight(isSelected ? .semibold : .regular))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        // WHY THE LABEL IS CAPPED AND THE GLYPH IS NOT
                        // --------------------------------------------
                        // iOS does the same thing: a tab bar's words stop growing at some point,
                        // because five nouns across 390 pt cannot each be 31 pt and still be five
                        // words. At AX5 "Progress" was shrinking past its floor and truncating,
                        // which reads as a bug rather than as large text. The glyph stays sized
                        // for the touch target, the bar keeps its height, and VoiceOver still
                        // announces the full label — nothing is lost that a reader needs.
                        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                }
            }
            .foregroundStyle(isSelected ? ColorTokens.primary : ColorTokens.textSecondary)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background {
                if isSelected {
                    highlightPill
                }
            }
            // The whole column is the target, not the glyph and label individually.
            .contentShape(Capsule())
        }
        .buttonStyle(SFTabPressStyle(reduceMotion: reduceMotion))
        .accessibilityLabel(tab.title)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : [.isButton])
    }

    /// The travelling selection capsule. It sits INSIDE the glass bar rather than carrying
    /// its own material, a second glass layer on the first would muddy both, and a solid
    /// tint keeps the 5.8:1 label contrast the primary token was chosen for.
    private var highlightPill: some View {
        Capsule()
            .fill(
                LinearGradient(
                    colors: [
                        ColorTokens.primaryContainer,
                        ColorTokens.primaryContainer.opacity(0.72),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .overlay {
                Capsule().strokeBorder(ColorTokens.primary.opacity(0.20), lineWidth: 1)
            }
            .shadow(color: ColorTokens.primary.opacity(0.18), radius: 7, y: 2)
            .matchedGeometryEffect(id: "selection", in: highlight)
            .allowsHitTesting(false)
    }
}

// MARK: - Press feedback

/// A shallow press scale so the bar feels liquid under a thumb. Reduce Motion removes the
/// movement and keeps only the opacity change.
private struct SFTabPressStyle: ButtonStyle {

    let reduceMotion: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(reduceMotion ? 1 : (configuration.isPressed ? 0.94 : 1))
            .opacity(configuration.isPressed ? 0.82 : 1)
            .animation(Motion.instant, value: configuration.isPressed)
    }
}

// MARK: - Previews

private struct SFTabBarPreview: View {

    @State private var selection: SFTab = .home

    var body: some View {
        ZStack(alignment: .bottom) {
            LinearGradient(
                colors: [ColorTokens.surface, ColorTokens.primaryContainer],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            // Something for the glass to sample, so the material is visible in the preview
            // instead of a capsule over one flat colour.
            VStack(spacing: Spacing.s3) {
                ForEach(0..<6, id: \.self) { index in
                    RoundedRectangle(cornerRadius: Radius.l)
                        .fill(ColorTokens.surfaceVariant)
                        .frame(height: 58)
                        .padding(.horizontal, Layout.screenMargin)
                        .opacity(1 - Double(index) * 0.12)
                }
            }

            SFTabBar(selection: $selection)
        }
    }
}

#Preview("SFTabBar: liquid glass") {
    SFTabBarPreview()
}

#Preview("SFTabBar: dark") {
    SFTabBarPreview()
        .preferredColorScheme(.dark)
}
