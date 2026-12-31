//
//  SFContinueStudyingCarousel.swift
//  StudyForge
//
//  The "Continue studying" horizontal carousel of recent materials (step 3 of the Home
//  simplification).
//
//  WHY A CAROUSEL HERE
//  -------------------
//  It gives Home real content (the student's own latest material) and it is the second of the two
//  horizontal scrollers the screen allows itself: wide cards, one per material, snapping from one
//  to the next, the following card peeking in from the right.
//
//  HIDDEN WHEN EMPTY — there is no empty card: a carousel with nothing in it is just noise.
//  The screen owns that decision; this view is only drawn when there is at least one material.
//

import SwiftUI

struct SFContinueStudyingCarousel: View {

    /// Recent materials, newest first (the store already sorts so).
    let materials: [Material]

    /// The reader screen for a card — a closure (the `materialDestination` convention), because
    /// the carousel does not know the container.
    let materialDestination: (Material) -> AnyView

    /// "See all" — the Library screen, same closure convention.
    let seeAllDestination: () -> AnyView

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            // Step 4: the shared section header, its trailing action the "See all" link.
            SFSectionHeader(title: L10n.homeContinueStudying.string) {
                NavigationLink {
                    seeAllDestination()
                } label: {
                    Text(L10n.homeSeeAll.string)
                        .font(.sfFootnote.weight(.semibold))
                        .foregroundStyle(ColorTokens.primary)
                        .frame(minHeight: Layout.minTouchTarget)
                }
                .buttonStyle(.sfPress)
                .accessibilityLabel(L10n.homeSeeAll.string)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Spacing.s3) {
                    ForEach(materials) { material in
                        // Read the environment ONCE, out here. The scroll-transition closure below
                        // is `@Sendable`, so it cannot touch a main-actor environment property;
                        // a plain Bool captured by value keeps that closure Sendable and is the
                        // same value for every card in the row anyway.
                        let reducesMotion = reduceMotion

                        NavigationLink {
                            materialDestination(material)
                        } label: {
                            card(material)
                        }
                        .buttonStyle(.sfPress)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(material.title)
                        .accessibilityHint(L10n.homeResume.string)
                        // Step 3: a 260 pt card in a 393 pt screen, with the 16 pt content
                        // margin and a 12 pt gap: the next card peeks ~105 pt from the right —
                        // more than a sliver, so the swipe is legible; the 0.96 scale / 0.85
                        // opacity transition marks the off-centre card.
                        .scrollTransition(.animated(Motion.respecting(Motion.smooth, reduceMotion: reducesMotion))) { content, phase in
                            content
                                .scaleEffect(reducesMotion ? 1 : (phase.isIdentity ? 1 : 0.96))
                                .opacity(phase.isIdentity ? 1 : 0.85)
                        }
                    }
                }
                .scrollTargetLayout()
                .padding(.vertical, Spacing.s1)
            }
            // Same full-bleed treatment as the chip row (step 3): the Home content already
            // carries the 16 pt page margin, so cancel it and let the contentMargin put the
            // first card in line with the header above and the last card at the screen's edge.
            .contentMargins(.horizontal, Layout.screenMargin, for: .scrollContent)
            .scrollTargetBehavior(.viewAligned)
            .scrollClipDisabled()
            .padding(.horizontal, -Layout.screenMargin)
        }
    }

    /// One card: type icon, title (2 lines max), one-line subtitle, a progress bar and "Resume".
    private func card(_ material: Material) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            HStack(spacing: Spacing.s2) {
                Image(systemName: material.source.symbolName)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.primary)
                    .accessibilityHidden(true)

                Spacer(minLength: 0)

                Text(L10n.homeResume.string)
                    .font(.sfFootnote.weight(.semibold))
                    .foregroundStyle(ColorTokens.primary)
            }

            Text(material.title)
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textPrimary)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)

            Text(subtitle(for: material))
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textSecondary)
                .lineLimit(1)

            Spacer(minLength: 0)

            SFProgressBar(value: 0, label: material.title)
        }
        .padding(Spacing.s3)
        // Step 5: a fixed width (260) and a MINIMUM height of 120 — at accessibility sizes the
        // card grows taller rather than clipping its title, the width stays a readable measure.
        .frame(width: 260, alignment: .topLeading)
        .frame(minHeight: 120, alignment: .topLeading)
        .sfElevation(.card, radius: Radius.l)
    }

    private func subtitle(for material: Material) -> String {
        material.tags.isEmpty ? material.source.title : material.tags.map { "#\($0)" }.joined(separator: " ")
    }
}

// MARK: - Previews

#Preview("SFContinueStudyingCarousel") {
    NavigationStack {
        SFContinueStudyingCarousel(
            materials: Material.samples,
            materialDestination: { _ in AnyView(Text("Reader")) },
            seeAllDestination: { AnyView(Text("Library")) }
        )
        .padding(.vertical, Layout.screenMargin)
        .background(ColorTokens.surface)
    }
    .preferredColorScheme(.dark)
}
