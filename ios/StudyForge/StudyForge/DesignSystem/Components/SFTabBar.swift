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

    /// The tabs that occupy a regular slot in the bar. Study is drawn as the raised centre
    /// button instead — it is still a tab (same `TabView`, same selection binding), it just
    /// looks different because it is the one thing the screen wants to invite a thumb into.
    static var regularTabs: [SFTab] { allCases.filter { $0 != .study } }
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

/// The long-press shortcuts on the raised Study button. Each names a screen that already
/// exists; the shell decides how to reach it, so the bar stays presentation-only.
enum StudyShortcut: String, CaseIterable, Sendable {
    case askQuestion
    case quizMe
    case uploadMaterial
}

/// How much bottom space the floating tab bar takes, published to pages that place something
/// PINNED above it (the Study composer). A page that hosts its own `safeAreaInset` cannot see the
/// shell's inset — the two are in different layouts — so the shell passes the clearance down.
private struct FloatingBarClearanceKey: EnvironmentKey {
    static let defaultValue: CGFloat = 0
}

extension EnvironmentValues {
    /// Bottom clearance reserved by the floating tab bar, in points. Zero outside the shell.
    var floatingBarClearance: CGFloat {
        get { self[FloatingBarClearanceKey.self] }
        set { self[FloatingBarClearanceKey.self] = newValue }
    }
}

/// The floating Liquid Glass bar.
///
/// Presentation only: it reads and writes a selection binding and knows nothing about the
/// screens. `SignedInShellView` owns which root each tab shows.
struct SFTabBar: View {

    @Binding var selection: SFTab

    /// What a long-press on the raised Study button asks for. `nil` on the previews and any
    /// caller that only cares about selection — the items then just switch to Study, which is
    /// still an existing destination.
    var onStudyShortcut: ((StudyShortcut) -> Void)? = nil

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
            // The regular tabs, split either side of the centre button so the gap in the
            // capsule is where the raised Study button sits. Library | [study] | Progress.
            tabButton(.home)
            tabButton(.library)

            // The "notch": clear space each side of where the Study button floats, so "Library"
            // and "Progress" never touch the circle and the four tabs stay evenly spaced (each
            // `.frame(maxWidth: .infinity)` shares what is left of the bar). The button itself
            // is an overlay, not an HStack item, so the pill keeps its 52 pt row height while the
            // 64 pt circle rises above it.
            Spacer(minLength: 0)
                .frame(width: Self.studyGutter * 2 + Self.studyButtonSize)

            tabButton(.progress)
            tabButton(.profile)
        }
        .padding(Spacing.s1)
        .frame(maxWidth: maxBarWidth)
        .overlay(alignment: .top) {
            // The raised Study button, centred over the notch. Overlaid rather than an HStack
            // item so it can float 18 pt above the pill's top edge without the bar's row height
            // growing — a 64 pt circle inside a 52 pt row would inflate the bar every other tab
            // lives in.
            //
            // Step 3: a small "Study" caption under the circle, in the notch where a tab label
            // would sit — the caption2 step, accent when Study is selected, secondary otherwise.
            VStack(spacing: 0) {
                studyButton
                Text(SFTab.study.title)
                    .font(.sfCaption2.weight(selection == .study ? .semibold : .regular))
                    .foregroundStyle(selection == .study ? ColorTokens.primary : ColorTokens.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .accessibilityHidden(true)
            }
            .offset(y: -Self.studyButtonLift)
        }
        // Step 3: a PERMANENT backdrop behind the whole bar — a material and a ~100 pt fade,
        // independent of scroll offset, extending above the pill to sit behind the raised Study
        // button too. The pill's own material stops the bleed THROUGH the capsule; this stops
        // content showing around the circle and in the gap between the pill and the button at
        // rest. A background (not a sibling), so it cannot change the inset's height.
        .background(alignment: .bottom) {
            GeometryReader { proxy in
                SFBottomBarBackdrop(height: proxy.size.height + Self.studyButtonLift + Spacing.s6)
            }
            .allowsHitTesting(false)
            .ignoresSafeArea(edges: .bottom)
        }
        // The pill's own backing: a material the content CANNOT bleed through. The old glass
        // effect sampled what scrolled underneath, so a blue control passing behind turned the
        // whole capsule blue and dragged the labels' contrast with it. `.ultraThinMaterial` over
        // a solid `surface` tint reads as a frosted layer without the colour bleed, and the 1 px
        // hairline stroke gives the capsule an edge against the page.
        .background {
            ZStack {
                // Near-opaque so a label behind the capsule at rest cannot read through it; the
                // `.ultraThinMaterial` over the top still blurs what little gets past the tint,
                // and the permanent backdrop behind the bar covers the surroundings.
                ColorTokens.surface.opacity(0.94)
                Rectangle().fill(.ultraThinMaterial).opacity(0.55)
            }
            .clipShape(Capsule())
        }
        .overlay {
            Capsule()
                .strokeBorder(ColorTokens.hairline, lineWidth: 1)
                .allowsHitTesting(false)
        }
        .overlay(alignment: .topLeading) {
            // A hairline of light along the top-left edge — the detail that makes the surface
            // read as a physical object rather than a flat slab. Decorative, not announced.
            Capsule()
                .strokeBorder(
                    LinearGradient(
                        colors: [.white.opacity(0.45), .white.opacity(0.03)],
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
        // The bar reports its own height so each page can reserve exactly that much. A guessed
        // constant is the bug this replaces: the bar floats over the content rather than
        // shortening it, so any number smaller than the bar leaves the bottom row unreachable
        // (reported twice, 10 Dec 2026). Measured, it also tracks Dynamic Type.
        .background {
            GeometryReader { proxy in
                Color.clear.preference(key: TabBarHeightPreferenceKey.self, value: proxy.size.height)
            }
        }
        // The bar's own bottom padding is part of what it covers, so the measured height is
        // taken around the padded bar (the geometry above is inside it and misses the 8 pt).
        .background {
            GeometryReader { proxy in
                Color.clear.preference(key: TabBarHeightPreferenceKey.self, value: proxy.size.height)
            }
        }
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

    // MARK: The raised Study button

    /// Diameter of the raised Study button. 64 pt: comfortably above the 44 pt minimum and the
    /// size that reads as "this is a button, not a tab icon".
    static let studyButtonSize: CGFloat = 64

    /// How far the Study button floats above the top edge of the bar.
    static let studyButtonLift: CGFloat = 18

    /// Clear space each side of the Study button's notch, so "Library" and "Progress" never
    /// touch the circle.
    static let studyGutter: CGFloat = 12

    /// The one raised, accented control: the AI companion is the thing the app invites a thumb
    /// into, and the design puts it in the centre, above the bar, where a tab would otherwise be.
    ///
    /// Still a tab: it writes the same `selection` binding, so the `TabView` swaps to the Study
    /// root exactly as a zone tap would, and `SFTabBarTests` still pin the five-value spine.
    /// A full-screen `fullScreenCover` was considered and rejected — it would need a second
    /// selection state and a close affordance, i.e. logic, not a UI change.
    private var studyButton: some View {
        let isSelected = selection == .study

        return Button {
            guard !isSelected else { return }
            selection = .study
        } label: {
            // White sparkle on the brand gradient: blue → indigo, with a soft blue glow and a
            // 1 px inner highlight stroke so the circle reads as a raised physical button.
            Image(systemName: "sparkles")
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: Self.studyButtonSize, height: Self.studyButtonSize)
                .background(studyFill, in: Circle())
                .overlay {
                    Circle()
                        .strokeBorder(
                            LinearGradient(
                                colors: [.white.opacity(0.6), .white.opacity(0.08)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                        .allowsHitTesting(false)
                }
                .shadow(color: ColorTokens.primary.opacity(0.35), radius: 16, y: 6)
                .scaleEffect(isSelected ? 1.04 : 1)
                .animation(
                    Motion.respecting(Motion.snappy, reduceMotion: reduceMotion),
                    value: isSelected
                )
        }
        // Press: scale 0.92 with .snappy and a medium impact haptic (SFPressStyle already
        // carries both — Reduce Motion drops the scale and keeps the dim).
        .buttonStyle(SFPressStyle(scale: 0.92, haptic: .impact(weight: .medium)))
        .accessibilityLabel(SFTab.study.title)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : [.isButton])
        .contextMenu {
            // Long-press shortcuts. Each routes to a screen that already exists — the shell
            // decides how (a closure), and with no closure the item still lands on Study.
            Button {
                shortcut(.askQuestion)
            } label: {
                Label(L10n.tabStudyAskQuestion.string, systemImage: "bubble.left.and.bubble.right")
            }
            Button {
                shortcut(.quizMe)
            } label: {
                Label(L10n.tabStudyQuizMe.string, systemImage: "checklist")
            }
            Button {
                shortcut(.uploadMaterial)
            } label: {
                Label(L10n.tabStudyUpload.string, systemImage: "square.and.arrow.up")
            }
        }
    }

    /// The circle's fill: the brand accent — blue (`primary`) into indigo (`brandIndigo`),
    /// top-leading to bottom-trailing so the light falls the way it does on the rest of the app.
    private var studyFill: LinearGradient {
        LinearGradient(
            colors: [ColorTokens.primary, ColorTokens.brandIndigo],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    /// A long-press shortcut: the shell's handler if it has one, else just select Study.
    private func shortcut(_ action: StudyShortcut) {
        if let onStudyShortcut {
            onStudyShortcut(action)
        } else {
            selection = .study
        }
    }
}

// MARK: - Backdrop behind the whole bar

/// The permanent layer behind the floating bar (step 3): a frosted material and a fade from
/// clear (top) to `surface` (bottom), full width, `height` points tall, pinned to the bottom.
///
/// WHY A SEPARATE LAYER RATHER THAN THE PILL'S OWN BACKGROUND
/// ----------------------------------------------------------
/// The pill's capsule backing stops content bleeding THROUGH the pill, but it is only as wide
/// and as tall as the capsule. The raised Study button floats 18 pt above the pill with a gap
/// around it — and content scrolling behind the bar at rest was visible in that gap and around
/// the button. This layer is drawn behind the bar, extends `height` points up from the bottom
/// (the bar's own height + the button's lift + a gutter), and ignores the bottom safe area so
/// the home-indicator strip is covered too. It does not move with the scroll offset — it is the
/// bar's background, not the scroll view's.
struct SFBottomBarBackdrop: View {

    /// How tall the fade is, measured from the bottom of the screen (the bottom safe area is
    /// ignored, so the visible height on screen is this plus the home-indicator inset).
    let height: CGFloat

    var body: some View {
        ZStack(alignment: .bottom) {
            // The frosted material — the part that stops content showing through as a blur
            // around the button and the capsule's edge. Fades with the gradient so the top of
            // the backdrop is invisible.
            //
            // The stops matter: the fade has to be OPAQUE by the time it reaches the pill's lower
            // edge, or a label sitting behind the bar at rest still reads through the bottom half
            // of the capsule (seen on the first render of this backdrop: "Quizzes" and "Study
            // plan" showed through the bottom strip). Clear at the very top, solid at 0.55 and
            // below.
            LinearGradient(
                stops: [
                    .init(color: ColorTokens.surface.opacity(0), location: 0),
                    .init(color: ColorTokens.surface, location: 0.55),
                    .init(color: ColorTokens.surface, location: 1),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: height)

            // A thin material over it so the blur reads on the capsule's surroundings.
            Rectangle()
                .fill(.ultraThinMaterial)
                .opacity(0.35)
                .mask(
                    LinearGradient(
                        colors: [.clear, .black],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(height: height)
        }
        .frame(maxWidth: .infinity)
        .frame(height: height, alignment: .bottom)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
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
