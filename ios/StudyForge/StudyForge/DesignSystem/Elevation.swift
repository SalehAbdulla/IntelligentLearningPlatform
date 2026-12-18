//
//  Elevation.swift
//  StudyForge
//
//  HOW DEPTH IS EXPRESSED: one modifier, one ladder, and the two gradients that carry it.
//
//  WHY THE APP NEEDED THIS AT ALL
//  ------------------------------
//  Every card in the app was `surfaceVariant` with `Radius.l` and no shadow, so a study-plan hero,
//  a settings row and a stat tile all had the same weight. A screen made of equally loud boxes has
//  no hierarchy to read — the eye finds no entry point and the whole thing looks flat even though
//  each individual card looks fine.
//
//  HOW DEPTH IS BUILT HERE (in priority order)
//  -------------------------------------------
//  1. A VALUE STEP. `surfaceVariant` -> `surfaceElevated` is doing most of the work. On an OLED
//     phone in a dim room a shadow is nearly invisible; a lighter panel is not.
//  2. A 1 pt HAIRLINE in `ColorTokens.hairline`, so two adjacent blues have an edge rather than a
//     haze. This is the detail that makes layered surfaces feel drawn rather than stacked.
//  3. A SHADOW, small and diffuse, as the last 10%. It is what tells the eye the card is *above*
//     the page when the two values are close.
//
//  Everything uses `.continuous` corners: iOS draws those with a smoother curve than a circular
//  radius, and mixing the two styles across one screen is visible at the corners.
//

import SwiftUI

/// The elevation ladder. Four levels, and no screen needs more.
enum Elevation: String, CaseIterable, Sendable {

    /// A resting panel: a list row, a secondary card. Barely lifted.
    case card

    /// A card that carries content worth reading: the due tiles, a subject row.
    case raised

    /// The one thing on a screen asking to be tapped: Home's Today card.
    case hero

    /// Chrome that floats over content: the tab bar, a composer.
    case floating

    /// Shadow blur radius.
    var radius: CGFloat {
        switch self {
        case .card: return 12
        case .raised: return 18
        case .hero: return 26
        case .floating: return 22
        }
    }

    /// Vertical offset. Larger elevation sits further from the page, so its shadow falls lower.
    var y: CGFloat {
        switch self {
        case .card: return 2
        case .raised: return 6
        case .hero: return 10
        case .floating: return 9
        }
    }

    /// Shadow opacity. Deliberately low: the value step above carries the hierarchy, and a heavy
    /// shadow on a dark surface reads as a smudge rather than as height.
    var opacity: Double {
        switch self {
        case .card: return 0.10
        case .raised: return 0.14
        case .hero: return 0.20
        case .floating: return 0.16
        }
    }
}

// MARK: - Surface modifier

extension View {

    /// Lays this content on a surface at `level`.
    ///
    /// - Parameters:
    ///   - level: how far above the page the surface sits.
    ///   - radius: corner radius, from `Radius`. Continuous by default.
    ///   - fill: the surface colour. `surfaceVariant` is right for most cards; a hero passes
    ///     `surfaceElevated`, and a surface with its own gradient passes `.clear`.
    ///   - hairline: whether to draw the 1 pt edge. On for anything that sits ON another surface,
    ///     off for a full-bleed panel that meets the page directly.
    func sfElevation(
        _ level: Elevation = .card,
        radius: CGFloat = Radius.l,
        fill: Color = ColorTokens.surfaceVariant,
        hairline: Bool = true
    ) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)

        return self
            .background(fill, in: shape)
            .overlay {
                if hairline {
                    shape.strokeBorder(ColorTokens.hairline, lineWidth: 1)
                }
            }
            .shadow(color: .black.opacity(level.opacity), radius: level.radius, y: level.y)
    }

    /// A hairline on its own, for a surface whose background comes from somewhere else.
    func sfHairline(radius: CGFloat = Radius.l, color: Color = ColorTokens.hairline) -> some View {
        overlay {
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .strokeBorder(color, lineWidth: 1)
                .allowsHitTesting(false)
        }
    }
}

// MARK: - Gradients

/// The two gradients the design uses. Both are washes, not decoration: they are how a surface says
/// "this one is different" without a second accent colour.
enum Gradients {

    /// The hero card: elevated surface drifting into the brand container. Top-leading to
    /// bottom-trailing, because that is the direction light falls in the rest of the app.
    static var hero: LinearGradient {
        LinearGradient(
            colors: [
                ColorTokens.surfaceElevated,
                ColorTokens.primaryContainer.opacity(0.9),
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    /// The 1 pt highlight along the top-left edge of a glass surface. White into nothing, so it
    /// reads as a reflection rather than as a border.
    static var glassEdge: LinearGradient {
        LinearGradient(
            colors: [.white.opacity(0.55), .white.opacity(0.04)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    /// The Home hero's wash (step 3): a SUBTLE blue → indigo gradient — the elevated surface
    /// drifting into the brand indigo at low opacity, so the card reads as branded without
    /// turning into a bright slab. Same direction as `hero`.
    static var heroBrand: LinearGradient {
        LinearGradient(
            colors: [
                ColorTokens.surfaceElevated,
                ColorTokens.brandIndigo.opacity(0.35),
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    /// The hero's Start button fill: the brand accent — blue → indigo, the same pair as the
    /// raised Study button, so the two most-inviting controls on the screen agree.
    static var accentFill: LinearGradient {
        LinearGradient(
            colors: [ColorTokens.primaryFill, ColorTokens.brandIndigo],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

// MARK: - Previews

#Preview("Elevation ladder") {
    ScrollView {
        VStack(spacing: Spacing.s6) {
            ForEach(Elevation.allCases, id: \.self) { level in
                VStack(alignment: .leading, spacing: Spacing.s2) {
                    Text(level.rawValue.capitalized)
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textSecondary)

                    Text("A surface at \(level.rawValue) level")
                        .font(.sfBodyEmph)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(Spacing.s4)
                        .sfElevation(
                            level,
                            fill: level == .hero ? ColorTokens.surfaceElevated : ColorTokens.surfaceVariant
                        )
                }
            }

            // The wash the Home hero sits on, plus the hairline that keeps its edge crisp.
            Text("Hero wash")
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(Spacing.s6)
                .background(Gradients.hero, in: .rect(cornerRadius: Radius.xl, style: .continuous))
                .sfHairline(radius: Radius.xl)
                .shadow(color: .black.opacity(Elevation.hero.opacity), radius: Elevation.hero.radius, y: Elevation.hero.y)
        }
        .padding(Layout.screenMargin)
    }
    .background(ColorTokens.background)
    .preferredColorScheme(.dark)
}
