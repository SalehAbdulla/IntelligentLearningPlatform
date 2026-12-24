//
//  MaterialActionsSheet.swift
//  StudyForge
//
//  C11 — `34_Material_GenerateActionSheet`: everything that can be made from this material.
//
//  WHY IT IS ONE SHEET OF FOUR LINKS AND NOT FOUR SCREENS
//  ------------------------------------------------------
//  Each action already has its own configuration screen (F03's flow, F04's card setup, F05's quiz
//  setup, F06's plan). The sheet's job is to be the one place a student finds them from a
//  material — so it carries four titles, one honest line each about what will be made, and the
//  route.
//
//  WHY THE COST LINE IS NOT A NUMBER
//  ---------------------------------
//  `AICostGovernor` estimates in micros-of-a-request, which is a useful budget for the app and a
//  meaningless sentence for a student ("2 µ"). Rather than print a number that looks precise and
//  is not, each row says what it produces, and the generators themselves show the engine before
//  anything runs.
//

import SwiftUI

struct MaterialActionsSheet: View {

    let container: AppContainer
    let material: Material

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Spacing.s3) {
                    action(
                        title: L10n.librarySummarise.string,
                        detail: L10n.materialActionSummaryDetail.string,
                        systemImage: "doc.text",
                        destination: SummaryFlowView(
                            material: material,
                            router: container.ai,
                            store: container.summaries,
                            // The student's saved B02 answer, not the `.visual` default — the
                            // choice now actually shapes the generated summary (it was unused).
                            learningStyle: container.learningStyle,
                            targetGrade: container.targetGrade
                        )
                    )

                    action(
                        title: L10n.libraryMakeCards.string,
                        detail: L10n.materialActionCardsDetail.string,
                        systemImage: "rectangle.stack",
                        destination: FlashcardGenerateView(
                            initialMaterial: material,
                            materialStore: container.materials,
                            deckStore: container.decks,
                            router: container.ai,
                            learningStyle: container.learningStyle,
                            targetGrade: container.targetGrade
                        )
                    )

                    action(
                        title: L10n.quizTitle.string,
                        detail: L10n.materialActionQuizDetail.string,
                        systemImage: "checklist",
                        destination: QuizGenerateView(
                            initialMaterial: material,
                            materialStore: container.materials,
                            quizStore: container.quizzes,
                            router: container.ai,
                            learningStyle: container.learningStyle,
                            targetGrade: container.targetGrade
                        )
                    )

                    action(
                        title: L10n.planTitle.string,
                        detail: L10n.materialActionPlanDetail.string,
                        systemImage: "calendar",
                        destination: StudyPlanView(store: container.studyPlans)
                    )

                    Text(L10n.materialActionsNote.string)
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, Spacing.s2)
                }
                .padding(Layout.screenMargin)
                .frame(maxWidth: Layout.maxContentWidth)
                .frame(maxWidth: .infinity)
            }
            .background(ColorTokens.surface)
            .navigationTitle(L10n.materialActionsTitle.string)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.commonClose.string) { dismiss() }
                }
            }
        }
    }

    /// One destination. Generic over the destination so the four unrelated screens need no type
    /// erasure — each call site passes its own concrete view.
    private func action<Destination: View>(
        title: String,
        detail: String,
        systemImage: String,
        destination: Destination
    ) -> some View {
        NavigationLink {
            destination
        } label: {
            HStack(spacing: Spacing.s3) {
                Image(systemName: systemImage)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.primary)
                    .frame(width: Spacing.s10, height: Spacing.s10)
                    .background(ColorTokens.primaryContainer, in: .rect(cornerRadius: Radius.m))
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: Spacing.s1) {
                    Text(title)
                        .font(.sfBodyEmph)
                        .foregroundStyle(ColorTokens.textPrimary)

                    Text(detail)
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: Spacing.s2)

                Image(systemName: "chevron.forward")
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textTertiary)
                    .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
            .padding(Spacing.s4)
            .sfElevation(.card)
            .contentShape(Rectangle())
            .accessibilityElement(children: .combine)
        }
        .buttonStyle(.sfPress)
    }
}

// MARK: - Previews

#Preview("C11 material actions") {
    MaterialActionsSheet(
        container: .previewing(materials: InMemoryMaterialStore(seededWith: Material.samples)),
        material: Material.samples[0]
    )
}
