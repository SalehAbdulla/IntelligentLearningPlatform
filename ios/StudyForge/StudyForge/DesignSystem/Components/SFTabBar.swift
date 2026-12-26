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

/// What a floating bar needs to know about one of its regular tabs.
///
/// The bar was written for the student spine (`SFTab`) and is now shared with the tutor's
/// (§5, D35). This protocol is the seam: a tab type supplies its own title and glyphs, and the
/// bar supplies all of the chrome — pill, notch, raised centre button, backdrop, clearance —
/// once, so the two bars cannot drift apart.
protocol SFTabItem: CaseIterable, Hashable, Identifiable, Sendable {
    static var allCases: [Self] { get }
    var title: String { get }
    var systemImage: String { get }
    var selectedSystemImage: String { get }
    /// The four tabs drawn in the pill, in order. The centre tab is NOT in this array: it is the
    /// raised button, and the pill's notch is cut for it.
    static var regularTabs: [Self] { get }
    /// The tab the raised centre button is. The bar draws the circle from this value's glyph
    /// only when the configuration has no explicit centre symbol (the student bar's rule today).
    static var centreTab: Self { get }
    /// Whether this tab is the raised centre button.
    var isCentre: Bool { get }
}

extension SFTab: SFTabItem {
    static var centreTab: SFTab { .study }
    var isCentre: Bool { self == .study }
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

/// The bar's pill with a circular notch cut out of the centre of its top edge (step 1).
///
/// WHY A SHAPE AND NOT A CAPSULE WITH A BUTTON ON TOP
/// ---------------------------------------------------
/// The tab bar used to be a plain `Capsule()` with the Study button floating over it as an
/// overlay. The capsule's 1 pt hairline stroke was a full capsule, so the stroke ran straight
/// across the circle wherever they overlapped — the Study button straddled the border and the
/// border showed through it. Cutting a circular notch out of the shape and stroking the NOTCHED
/// path means the hairline follows the curve of the notch and never crosses the button: the
/// button sits in the notch, and the stroke arcs around it.
///
/// The notch is centred on the top edge and its radius is the button's radius plus
/// `SFTabBar.notchGap` — the 8 pt gap between the circle and the pill's edge.
struct SFNotchedBarShape: Shape {

    /// Corner radius of the outer pill (its half-height, so the ends are fully rounded).
    var cornerRadius: CGFloat

    /// Radius of the circular notch at the centre of the top edge.
    var notchRadius: CGFloat

    /// How far the notch's centre sits from the top edge. Zero puts the circle's centre ON the
    /// edge — the top half of the notch is outside the pill's rectangle, so the cut is a
    /// half-disc dropping into the bar.
    var notchCentreY: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        var path = Path()

        // The outer pill, as a rounded rectangle (continuous-style corners approximated by a
        // uniform radius = half the height).
        path.addRoundedRect(
            in: rect,
            cornerSize: CGSize(width: min(cornerRadius, rect.height / 2), height: min(cornerRadius, rect.height / 2)),
            style: .continuous
        )

        // The notch: a full circle centred on the top edge. With the even-odd fill rule the
        // overlap subtracts from the pill — the bottom half of the circle is the cut; the top
        // half is outside the pill anyway.
        let centre = CGPoint(x: rect.midX, y: rect.minY + notchCentreY)
        let notch = CGRect(
            x: centre.x - notchRadius,
            y: centre.y - notchRadius,
            width: notchRadius * 2,
            height: notchRadius * 2
        )
        path.addEllipse(in: notch)

        return path
    }
}

/// The floating Liquid Glass bar.
///
/// Presentation only: it reads and writes a selection binding and knows nothing about the
/// screens. `SignedInShellView` owns which root each tab shows.
/// The raised centre button's configuration.
///
/// Two bars share this shape: the student spine's **Study** (its tab, sparkle + "Study" caption,
/// three long-press shortcuts) and the tutor's **Create** (no tab — it presents the course
/// editor — a plus + "Create", no menu). Everything else about the circle (size, lift, notch,
/// gradient, glow, press, haptic) is the bar's own and is not configurable on purpose.
struct SFTabCentre {
    /// The tab the button selects. `nil` for an action-only centre (tutor's Create), which calls
    /// `onTap` instead and is never drawn as selected.
    var tab: AnyHashable? = nil
    /// The caption inside the circle. `nil` uses the tab's own title.
    var caption: String? = nil
    /// The glyph inside the circle. `nil` uses the tab's own systemImage.
    var symbol: String? = nil
    /// The VoiceOver label. `nil` uses the caption.
    var accessibilityLabel: String? = nil
    /// Called on tap when the centre is action-only, or alongside the selection otherwise.
    var onTap: (() -> Void)? = nil
    /// Whether the long-press menu (the three Study shortcuts) is offered.
    var showsShortcuts: Bool = true

    /// The student spine's Study button — the bar's original behaviour, unchanged.
    /// Computed rather than a stored `static let`: `SFTabCentre` carries closures (not `Sendable`),
    /// and a stored global would trip strict concurrency.
    static var `default`: SFTabCentre { SFTabCentre() }

    /// The tutor's Create button: a plus, the word "Create", no tab, no menu.
    static func create(caption: String, accessibilityLabel: String, onTap: @escaping () -> Void) -> SFTabCentre {
        SFTabCentre(caption: caption, symbol: "plus", accessibilityLabel: accessibilityLabel,
                    onTap: onTap, showsShortcuts: false)
    }
}

struct SFTabBar<Tab: SFTabItem>: View {

    @Binding var selection: Tab

    /// What the raised centre button says and does. The default is the student spine's Study
    /// button (its own glyph as the caption, three long-press shortcuts). The tutor passes
    /// `SFTabCentre.create` — the same circle with a plus and the word "Create".
    var centre: SFTabCentre = .default

    /// What a long-press on the raised Study button asks for. `nil` on the previews and any
    /// caller that only cares about selection — the items then just switch to Study, which is
    /// still an existing destination.
    var onStudyShortcut: ((StudyShortcut) -> Void)? = nil

    /// Per-tab counts for the badge (the tutor's Review tab). Keyed by the tab's id, so the
    /// bar does not need to know what a "count" means; a missing or zero entry draws nothing.
    var badges: [Tab.ID: Int] = [:]

    /// Called when the ALREADY-selected tab is tapped again. The shell uses this to pop that
    /// tab's stack back to its root — tapping "Profile" while inside a pushed screen of Profile
    /// should take you to Profile, not do nothing. `nil` keeps the old inert behaviour.
    var onReselect: ((Tab) -> Void)? = nil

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
        // Step 1: a ZStack — the notched pill on the bottom layer, the Study button ABOVE it
        // (higher zIndex) centred on the notch. The container is deliberately NOT clipped
        // (no `.clipShape` / `.clipped`), so the button's blue glow is not cut off by the pill.
        ZStack(alignment: .top) {
            // ── the pill, with a circular notch cut out of its centre-top ──────────────
            // The HStack is the pill's only sized content; the caption is an overlay on it, so
            // the pill's height is intrinsic (the tabs row + its padding) and it cannot stretch
            // to the safeAreaInset's full proposal.
            HStack(spacing: Spacing.s1) {
                tabButton(Tab.regularTabs[0])
                tabButton(Tab.regularTabs[1])

                // The notch's width: the circle plus a 12 pt gutter each side, so the two tabs
                // beside it never touch the circle and the four tabs stay evenly spaced
                // (each `.frame(maxWidth: .infinity)` shares what is left of the bar).
                Spacer(minLength: 0)
                    .frame(width: Self.notchWidth)

                tabButton(Tab.regularTabs[2])
                tabButton(Tab.regularTabs[3])
            }
            .padding(.horizontal, Spacing.s2)
            .padding(.top, Self.pillTopPadding)
            .padding(.bottom, Self.pillBottomPadding)
            // Step 1: the "Study" caption lives INSIDE the Study circle (below the sparkle) —
            // the separate caption row is gone. Option (a), a caption on the same baseline as
            // the tab labels, is impossible with the notch: the notch reaches 40 pt below the
            // pill's top edge, which is exactly where the label band is. So the pill returns to
            // its previous ~64 pt height and "Study" is part of the button.
            .frame(maxWidth: maxBarWidth)
            // The pill's shape: a rounded rect with a circular notch at the centre of the top
            // edge (the notch's centre is the pill's top edge line = the Study button's centre).
            .background {
                // Surface tint at ~90 % then the material on top — opaque enough that a label
                // behind the bar at rest cannot read through it, with the frost still visible.
                let shape = SFNotchedBarShape(
                    cornerRadius: Self.pillCornerRadius,
                    notchRadius: Self.notchRadius,
                    notchCentreY: Self.studyCentreBelowTop
                )
                shape
                    .fill(ColorTokens.surface.opacity(0.9))
                    .overlay {
                        Rectangle()
                            .fill(.ultraThinMaterial)
                            .mask(shape.fill(style: FillStyle(eoFill: true)))
                    }
                    .compositingGroup()
                    .shadow(color: .black.opacity(0.16), radius: 22, y: 9)
            }
            // The 1 px hairline stroke follows the NOTCHED path, so it curves around the circle
            // and never crosses the Study button (the bug this shape exists for).
            .overlay {
                SFNotchedBarShape(
                    cornerRadius: Self.pillCornerRadius,
                    notchRadius: Self.notchRadius,
                    notchCentreY: Self.studyCentreBelowTop
                )
                .stroke(ColorTokens.hairline, lineWidth: 1)
                .allowsHitTesting(false)
            }
            .overlay(alignment: .topLeading) {
                // A hairline of light along the top-left edge — the detail that makes the surface
                // read as a physical object rather than a flat slab. Decorative, not announced.
                SFNotchedBarShape(
                    cornerRadius: Self.pillCornerRadius,
                    notchRadius: Self.notchRadius,
                    notchCentreY: Self.studyCentreBelowTop
                )
                .stroke(
                    LinearGradient(
                        colors: [.white.opacity(0.45), .white.opacity(0.03)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.75
                )
                .allowsHitTesting(false)
            }

            // ── the Study button, ABOVE the pill, centred on the notch ─────────────────
            // Step 1: its centre sits `studyCentreBelowTop` (14 pt) BELOW the pill's top edge,
            // so only `studyButtonLift` (14 pt) of the 56 pt circle rises above the bar and the
            // rest sits in the notch cut for it. The offset is the centre's position relative
            // to the ZStack's top (= the pill's top). zIndex keeps it on top of the pill's
            // stroke, and the ZStack is not clipped, so the glow shows.
            studyButton
                .offset(y: Self.studyCentreBelowTop - Self.studyRadius)
                .zIndex(1)
        }
        .padding(.horizontal, Layout.screenMargin)
        .padding(.bottom, Spacing.s2)
        // The permanent backdrop behind the whole bar (step 2 of the lowering pass).
        //
        // It is attached AFTER the bar's horizontal padding, so its width is the SCREEN's — the
        // old placement was a background of the inner ZStack, only as wide as the pill's content
        // (32 pt narrower than the screen), which left the margins beside the bar uncovered.
        // `.ignoresSafeArea(edges: .bottom)` on the reader lets it run past the bar down through
        // the home-indicator safe area to the screen's bottom edge — the old placement stopped at
        // the ZStack's bottom, 8 pt above the bar's bottom, so a row could show between the bar
        // and the indicator.
        //
        // Total height = the (safe-area-extended) bar height + the circle's PROTRUSION
        // (`studyButtonLift`) + the fade band (`Spacing.s6`) + a `Spacing.s2` gutter ABOVE the
        // circle's top. The gradient's fade is the top `s6`, so with the gutter the fully-opaque
        // line lands 8 pt ABOVE the circle's top edge: the fade ends above that line, and a row
        // sitting just above the circle (the Development row did) is covered rather than half
        // showing through the fading band. Everything below the line — the circle, the pill,
        // the home indicator — is solid.
        .background(alignment: .bottom) {
            GeometryReader { proxy in
                let total = proxy.size.height + Self.studyButtonLift + Spacing.s6 + Spacing.s2
                SFBottomBarBackdrop(height: total)
                    .frame(width: proxy.size.width, height: total)
                    // GeometryReader places children at its top-leading; move the backdrop up so
                    // its BOTTOM is the reader's bottom (the screen bottom).
                    .offset(y: proxy.size.height - total)
            }
            .allowsHitTesting(false)
            .ignoresSafeArea(edges: .bottom)
        }
        // The bar reports its own height so each page can reserve exactly that much. Measured
        // around the padded pill so it tracks Dynamic Type and the caption.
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
        // The bar is CHROME: iOS tab bars do not scale with Dynamic Type, and at AX3 the glyphs
        // (`.title3`) and captions grew so large they overflowed the pill (caught 26 Dec 2026 from
        // the AX3 screenshots). Cap the whole bar at xxLarge — the labels stay readable, the bar
        // keeps its shape, and VoiceOver still reads the full names.
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }

    // MARK: Zones

    private func tabButton(_ tab: Tab) -> some View {
        let isSelected = tab == selection
        let badge = badges[tab.id] ?? 0

        return Button {
            // Tapping the ALREADY-selected tab re-selects it: the shell pops that tab's stack back
            // to its root (tapping "Profile" while inside a pushed Profile screen goes to
            // Profile). Without `onReselect` it stays inert, as before.
            guard !isSelected else {
                onReselect?(tab)
                return
            }
            selection = tab
        } label: {
            VStack(spacing: 2) {
                Image(systemName: isSelected ? tab.selectedSystemImage : tab.systemImage)
                    .font(.system(.title3, weight: isSelected ? .semibold : .regular))
                    .frame(height: 22)
                    // The count badge (the tutor's Review tab). It sits over the glyph's
                    // top-trailing corner; hidden at 0, "99+" above 99. Decorative for
                    // VoiceOver — the label below already carries the count.
                    .overlay(alignment: .topTrailing) {
                        if badge > 0 {
                            Text(badge > 99 ? "99+" : "\(badge)")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(ColorTokens.onError)
                                .lineLimit(1)
                                .fixedSize()
                                .padding(.horizontal, 4)
                                .frame(minWidth: 16, minHeight: 16)
                                .background(ColorTokens.error, in: .capsule)
                                .offset(x: 10, y: -5)
                                .accessibilityHidden(true)
                        }
                    }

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
            // Step 2: the column fills the 52 pt row height and CENTRES the icon + label in it;
            // the pill's top and bottom padding are the same 4 pt, so the tabs sit with equal
            // space above and below. The notch is cut out of the centre-top only — it changes
            // the shape's path, never this column's height or alignment, so it cannot push
            // the tabs down.
            .frame(maxWidth: .infinity, minHeight: 52, alignment: .center)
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
        .accessibilityValue(accessibilityValue(for: badge))
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : [.isButton])
    }

    /// "5 pending" for a badged tab, empty otherwise — the badge is decorative, so the count
    /// has to reach VoiceOver through the tab's own value.
    private func accessibilityValue(for badge: Int) -> String {
        badge > 0 ? L10n.tabPendingAccessibilityValue.string(badge) : ""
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

    /// Diameter of the raised Study button. 56 pt: comfortably above the 44 pt minimum.
    // NOTE: these are `static var` (returning a literal) rather than `static let` because
    // `SFTabBar` is generic over `Tab: SFTabItem` and Swift does not allow static STORED
    // properties in a generic type. Same numbers, same names, same call sites.
    static var studyButtonSize: CGFloat { 56 }

    /// The circle's radius.
    static var studyRadius: CGFloat { studyButtonSize / 2 }

    /// How far the circle's CENTRE sits BELOW the pill's top edge. Step 1: the button was lowered
    /// from sitting on the top edge (centre at the edge, ~32 pt above the bar) to 14 pt down into
    /// the pill, so only `studyButtonLift` of it rises above the bar.
    static var studyCentreBelowTop: CGFloat { 14 }

    /// How far the circle protrudes ABOVE the pill's top edge: `studyRadius − studyCentreBelowTop`
    /// (= 14 pt). This is the "lift" the page has to reserve — `SignedInShellView`'s
    /// `contentClearance` adds it, and the bottom backdrop's fade is derived from it.
    static var studyButtonLift: CGFloat { studyRadius - studyCentreBelowTop }

    /// Gap between the circle and the notch edge (step 1: 6 pt).
    static var notchGap: CGFloat { 6 }

    /// Radius of the notch cut out of the pill's top edge: the circle plus the gap. Centred at
    /// `studyCentreBelowTop` below the pill's top edge, so the notch's lowest point is
    /// `studyCentreBelowTop + notchRadius` (14 + 34 = 48) below the pill top.
    static var notchRadius: CGFloat { studyRadius + notchGap }

    /// The notch's full width: the circle plus the gap plus a 12 pt gutter each side, so
    /// "Library" and "Progress" never touch the cut-out.
    static var studyGutter: CGFloat { 12 }
    static var notchWidth: CGFloat { studyButtonSize + 2 * notchGap + 2 * studyGutter }

    /// Radius of the outer pill's corners. Large on purpose — the shape clamps it to half the
    /// pill's height, which makes the ends fully rounded (a capsule).
    static var pillCornerRadius: CGFloat { 999 }

    /// The pill's height. Step 1: raised from ~60 pt to 68 pt so there is at least 16 pt of
    /// solid pill below the notch: notch bottom at 48 → 68 − 48 = 20 pt solid.
    static var pillHeight: CGFloat { 68 }

    /// Room above the tabs row inside the pill. Equal to the bottom padding, so the four regular
    /// tabs (icon + label) are VERTICALLY CENTRED in the pill with equal space above and below.
    static var pillTopPadding: CGFloat { (pillHeight - 52) / 2 }

    /// Room below the tabs row inside the pill (same as the top — symmetric centring).
    static var pillBottomPadding: CGFloat { (pillHeight - 52) / 2 }

    /// The one raised, accented control: the AI companion is the thing the app invites a thumb
    /// into, and the design puts it in the centre, above the bar, where a tab would otherwise be.
    ///
    /// Still a tab: it writes the same `selection` binding, so the `TabView` swaps to the Study
    /// root exactly as a zone tap would, and `SFTabBarTests` still pin the five-value spine.
    /// A full-screen `fullScreenCover` was considered and rejected — it would need a second
    /// selection state and a close affordance, i.e. logic, not a UI change.
    private var studyButton: some View {
        // The centre tab: an explicit `centre.tab` if given; otherwise, for the default student
        // configuration (no `onTap` action-only marker), the type's own `centreTab` (Study).
        // An action-only centre (the tutor's Create — `onTap` set, no tab) has NO centre tab:
        // it is never drawn as selected and its tap calls the action instead.
        let isActionOnly = centre.onTap != nil && centre.tab == nil
        let centreTab: Tab? = isActionOnly ? nil : (centre.tab.flatMap { $0 as? Tab } ?? Tab.centreTab)
        let isSelected = centreTab.map { $0 == selection } ?? false
        let caption = centre.caption ?? centreTab?.title ?? ""
        let symbol = centre.symbol ?? centreTab?.systemImage ?? "sparkles"
        let label = centre.accessibilityLabel ?? caption

        return Button {
            if let centreTab {
                guard !isSelected else { return }
                selection = centreTab
            }
            centre.onTap?()
        } label: {
            // White glyph + the caption INSIDE the circle (step 1): the pill's caption
            // row is gone (the notch leaves no room for a fifth label on the same baseline).
            // Blue → indigo gradient, soft blue glow, 1 px inner highlight stroke.
            VStack(spacing: 0) {
                Image(systemName: symbol)
                    // Step 1: the 56 pt circle carries a 20 pt glyph.
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(.white)

                Text(caption)
                    .font(.sfCaption2.weight(.semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                    .accessibilityHidden(true)
            }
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
                // Step 1: the glow is smaller with the 56 pt circle — radius 12, opacity 0.30.
                .shadow(color: ColorTokens.primary.opacity(0.30), radius: 12, y: 5)
                .scaleEffect(isSelected ? 1.04 : 1)
                .animation(
                    Motion.respecting(Motion.snappy, reduceMotion: reduceMotion),
                    value: isSelected
                )
        }
        // Press: scale 0.92 with .snappy and a medium impact haptic (SFPressStyle already
        // carries both — Reduce Motion drops the scale and keeps the dim).
        .buttonStyle(SFPressStyle(scale: 0.92, haptic: .impact(weight: .medium)))
        .accessibilityLabel(label)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : [.isButton])
        .contextMenu {
            if centre.showsShortcuts {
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
        } else if let centreTab = centre.tab.flatMap({ $0 as? Tab }) ?? Optional(Tab.centreTab) {
            selection = centreTab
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
            // Step 3: the fade is a band of `Spacing.s6` at the very top of the backdrop (above
            // the Study circle's top); everything below that line — the circle, the top edge of
            // the pill, the pill itself — is FULLY OPAQUE. The backdrop's top is `s6` above the
            // circle's top, so the solid line lands exactly on the circle's top, and content
            // just above the pill at the sides of the circle is covered.
            let fadeBand = min(Spacing.s6, height)
            let solidFrom = fadeBand / max(height, 1)
            LinearGradient(
                stops: [
                    .init(color: ColorTokens.surface.opacity(0), location: 0),
                    .init(color: ColorTokens.surface, location: solidFrom),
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

#Preview("SFTabBar: AX3 (notch and caption)") {
    // At AX3 the tab labels are hidden (icons only) and the "Study" caption inside the circle is
    // capped at XXL, so the notch and the caption do not collide.
    SFTabBarPreview()
        .environment(\.dynamicTypeSize, .accessibility3)
        .preferredColorScheme(.dark)
}

/// Step 5: a card whose bottom edge sits exactly at the pill's top edge, and a second card that
/// continues BEHIND the bar — to verify the backdrop covers the content just above the pill at
/// the sides of the Study circle and behind the pill itself.
private struct SFTabBarEdgePreview: View {

    @State private var selection: SFTab = .home

    var body: some View {
        VStack(spacing: Spacing.s3) {
            Spacer(minLength: 0)

            // A card that ends exactly at the bar's top edge (its bottom edge is the pill's top).
            RoundedRectangle(cornerRadius: Radius.l, style: .continuous)
                .fill(ColorTokens.surfaceVariant)
                .frame(height: 80)
                .overlay(alignment: .leading) {
                    Text("Card edge on the pill's top")
                        .font(.sfBody)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .padding(.leading, Spacing.s4)
                }
                .padding(.horizontal, Layout.screenMargin)

            // Another card behind the bar's top: it extends down under the pill and the circle.
            RoundedRectangle(cornerRadius: Radius.l, style: .continuous)
                .fill(ColorTokens.primaryContainer)
                .frame(height: 120)
                .overlay(alignment: .topLeading) {
                    Text("Card behind the bar")
                        .font(.sfBody)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .padding(Spacing.s4)
                }
                .padding(.horizontal, Layout.screenMargin)
                .padding(.bottom, -80) // slides it under the bar
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(ColorTokens.surface)
        .overlay(alignment: .bottom) { SFTabBar(selection: $selection) }
        .preferredColorScheme(.dark)
    }
}

#Preview("SFTabBar: card edge on the pill's top") {
    SFTabBarEdgePreview()
}

/// Step 6: the bar at three screen widths — iPhone SE (375), standard (402) and Pro Max (440) —
/// to check the notch and the 12 pt gutters to Library/Progress at each. The bar is drawn inside
/// a fixed-width frame per width, so the three sit side by side.
private struct SFTabBarWidthsPreview: View {

    @State private var selection: SFTab = .home

    private static let widths: [(name: String, width: CGFloat)] = [
        ("SE 375", 375), ("Std 402", 402), ("Pro Max 440", 440),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {
                ForEach(Self.widths, id: \.name) { item in
                    VStack(alignment: .leading, spacing: Spacing.s1) {
                        Text(item.name)
                            .font(.sfFootnote)
                            .foregroundStyle(ColorTokens.textSecondary)
                        SFTabBar(selection: $selection)
                            .frame(width: item.width)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, Spacing.s6)
                    }
                    .frame(width: item.width)
                }
            }
            .padding(.vertical, Spacing.s6)
        }
        .background(ColorTokens.surface)
        .preferredColorScheme(.dark)
    }
}

#Preview("SFTabBar: 3 widths (SE · standard · Pro Max)") {
    SFTabBarWidthsPreview()
}

/// D35: the tutor configuration — four tabs (Studio · Courses · Review · Profile) with the raised
/// Create (+) button and the Review count badge, at the same three widths.
private struct SFTabBarTutorWidthsPreview: View {

    @State private var selection: TutorTab = .studio

    private static let widths: [(name: String, width: CGFloat)] = [
        ("SE 375", 375), ("Std 402", 402), ("Pro Max 440", 440),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {
                ForEach(Self.widths, id: \.name) { item in
                    VStack(alignment: .leading, spacing: Spacing.s1) {
                        Text(item.name)
                            .font(.sfFootnote)
                            .foregroundStyle(ColorTokens.textSecondary)
                        SFTabBar(
                            selection: $selection,
                            centre: .create(caption: L10n.tabCreate.string,
                                            accessibilityLabel: L10n.tabCreateAccessibility.string,
                                            onTap: {}),
                            badges: [TutorTab.review.id: 5]
                        )
                        .frame(width: item.width)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, Spacing.s6)
                    }
                    .frame(width: item.width)
                }
            }
            .padding(.vertical, Spacing.s6)
        }
        .background(ColorTokens.surface)
        .preferredColorScheme(.dark)
    }
}

#Preview("SFTabBar tutor: 3 widths + Review badge") {
    SFTabBarTutorWidthsPreview()
}

#Preview("SFTabBar tutor: AX3") {
    SFTabBarTutorWidthsPreview()
        .environment(\.dynamicTypeSize, .accessibility3)
}
