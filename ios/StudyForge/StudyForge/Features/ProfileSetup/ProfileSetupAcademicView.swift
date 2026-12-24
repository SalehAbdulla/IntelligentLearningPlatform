//
//  ProfileSetupAcademicView.swift
//  StudyForge
//
//  B01 — `11_ProfileSetup_Academic_{M1}` (docs/03 §B, P0). Step one of the profile
//  wizard: university picker, major field, year segmented control, enrolled-course
//  chips, Continue.
//
//  WHY THE PICKERS ALSO ACCEPT FREE TEXT
//  ------------------------------------
//  The catalogue is a starter set (see the note in `AcademicCatalogue`), and a global product
//  cannot enumerate every institution or course. So the catalogue's entries are offered as
//  quick-picks and the student can type their own: their institution, and any subject the list
//  lacks. A typed subject's NAME is its stored id, because there is no institutional catalogue
//  to key against: the student's own words are the source of truth, which is what makes this
//  screen usable outside one polytechnic. docs/03 §B records the same.
//

import SwiftUI

// Accessibility: each question's heading reads as one element, the illustrative glyph is hidden, and the
// university picker announces its value.

struct ProfileSetupAcademicView: View {

    @State private var viewModel: ProfileSetupAcademicViewModel

    /// Chip selection animates, so it has to respect Reduce Motion like everything else.
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The subject being typed into the add field: throwaway UI state, so it lives here
    /// rather than in the view model that owns the saved profile.
    @State private var draftCourse = ""

    init(
        profile: any ProfileService,
        catalogue: AcademicCatalogue,
        onContinue: @escaping (AcademicProfile) -> Void
    ) {
        _viewModel = State(
            initialValue: ProfileSetupAcademicViewModel(
                profile: profile,
                catalogue: catalogue,
                onSaved: onContinue
            )
        )
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {

                heading

                if let error = viewModel.error {
                    SFErrorBanner(
                        error: error,
                        onRecover: { Task { await viewModel.submit() } }
                    )
                }

                universityField
                majorField
                yearField
                coursesField
            }
            .padding(.horizontal, Layout.screenMargin)
            .padding(.top, Spacing.s4)
            .padding(.bottom, Spacing.s6)
            .frame(maxWidth: Layout.maxContentWidth)
            .frame(maxWidth: .infinity)
        }
        // The keyboard dismisses by dragging, so the pinned Continue is reachable without
        // hunting for a Done key.
        .scrollDismissesKeyboard(.interactively)
        .background(ColorTokens.surface)
        // Continue is PINNED to the bottom (was below the fold). Disabled until the four
        // required answers exist — and the bar SAYS what is missing, so the disabled button
        // explains itself instead of just doing nothing when tapped.
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: Spacing.s2) {
                if let summary = viewModel.missingSummary {
                    Text(summary)
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityIdentifier("profileAcademicStillNeeded")
                }
                SFPrimaryButton(
                    title: L10n.commonContinue.string,
                    isLoading: viewModel.isSubmitting,
                    isEnabled: viewModel.canContinue && !viewModel.isSubmitting,
                    action: { Task { await viewModel.submit() } },
                    loadingTitle: L10n.profileAcademicSubmitting.string
                )
            }
            .padding(.horizontal, Layout.screenMargin)
            .padding(.vertical, Spacing.s3)
            // Solid, so content scrolled behind the button never shows through it.
            .background(ColorTokens.surface)
        }
    }

    // MARK: Sections

    private var heading: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {

            // The wizard position, so a four-screen flow never feels open-ended.
            Text(viewModel.stepLabel)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.primary)
                .textCase(.uppercase)

            VStack(alignment: .leading, spacing: Spacing.s2) {
                Text(L10n.profileAcademicTitle.string)
                    .font(.sfTitleL)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                Text(L10n.profileAcademicSubtitle.string)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)

            // Every answer on this step is required (validation demands all four), so the
            // screen says so up front rather than leaving the student to guess which fields
            // matter — the review asked to "say which fields are optional".
            Text(L10n.profileAcademicAllRequired.string)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textSecondary)
        }
    }

    /// The university answer: the catalogue's institutions as one-tap ROWS plus an "Other"
    /// row that reveals a free-text field. The review asked for this over a field with chips
    /// under it — with two options, two rows + Other is one tap instead of reading, typing or
    /// realising the chips are tappable. "Other" keeps the typed-entry path a global product
    /// needs (a catalogue can never be the boundary).
    @ViewBuilder
    private var universityField: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            fieldLabel(L10n.profileAcademicUniversity.string)

            if viewModel.catalogue.universities.isEmpty {
                // No catalogue to suggest from: the typed field is the only way in.
                universalUniversityField
            } else {
                ForEach(viewModel.catalogue.universities, id: \.self) { name in
                    universityRow(name) { viewModel.selectUniversity(name) }
                }
                universityRow(
                    L10n.profileAcademicUniversityOther.string,
                    isSelected: viewModel.isUniversityOther
                ) { viewModel.selectOtherUniversity() }
                if viewModel.isUniversityOther {
                    universalUniversityField
                }
            }

            SFFieldFeedback(error: viewModel.liveUniversityError, hint: nil)
        }
    }

    /// One tappable institution. Selection is a radio glyph + fill + border weight (not
    /// colour alone — WCAG 1.4.1) and the `.isSelected` trait for VoiceOver.
    private func universityRow(_ name: String,
                               isSelected: Bool? = nil,
                               action: @escaping () -> Void) -> some View {
        let selected = isSelected ?? (viewModel.university == name && !viewModel.isUniversityOther)
        return Button(action: action) {
            HStack(spacing: Spacing.s3) {
                Image(systemName: selected ? "largecircle.fill.circle" : "circle")
                    .font(.sfTitleS)
                    .foregroundStyle(selected ? ColorTokens.primary : ColorTokens.textTertiary)
                    .accessibilityHidden(true)

                Text(name)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Spacing.s4)
            .frame(minHeight: Layout.minTouchTarget)
            .background(
                selected ? ColorTokens.primaryContainer : ColorTokens.surfaceVariant,
                in: .rect(cornerRadius: Radius.l)
            )
            .overlay {
                RoundedRectangle(cornerRadius: Radius.l)
                    .strokeBorder(
                        selected ? ColorTokens.primary : ColorTokens.outline,
                        lineWidth: selected ? 1.5 : 1
                    )
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
    }

    /// The free-text path ("Other"), which is where a typed institution goes.
    private var universalUniversityField: some View {
        SFTextField(
            label: L10n.profileAcademicUniversity.string,
            text: universityBinding,
            placeholder: L10n.profileAcademicUniversityPlaceholder.string,
            submitLabel: .next,
            autocapitalization: .words,
            autocorrectionDisabled: false,
            onSubmit: {},
            showsLabel: false
        )
    }

    /// `university` is optional: nil means "nothing chosen", which is what validation and the
    /// quick-pick ticks want, while a text field needs a plain `String`, so an all-whitespace
    /// value round-trips back to nil.
    private var universityBinding: Binding<String> {
        Binding(
            get: { viewModel.university ?? "" },
            set: { newValue in
                viewModel.university = newValue.trimmingCharacters(in: .whitespaces).isEmpty
                    ? nil
                    : newValue
                viewModel.didEdit(.university)
            }
        )
    }

    private var majorField: some View {
        SFTextField(
            label: L10n.profileAcademicMajor.string,
            text: $viewModel.major,
            placeholder: L10n.profileAcademicMajorPlaceholder.string,
            error: viewModel.liveMajorError,
            submitLabel: .next,
            // Programme names are proper nouns, so automatic capitalisation is right here
            // where it is wrong for an email address.
            autocapitalization: .words,
            autocorrectionDisabled: false,
            onSubmit: {}
        )
    }

    private var yearField: some View {
        SFSegmentedField(
            label: L10n.profileAcademicYear.string,
            selection: $viewModel.year,
            options: viewModel.catalogue.years,
            // Just the numeral: the field's own label is what makes it read as a year, so
            // "Year of study, 3" is announced without four spelled-out segments
            // truncating at AX5.
            title: { String($0) },
            error: viewModel.liveYearError
        )
    }

    private var coursesField: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {

            fieldLabel(L10n.profileAcademicCourses.string)

            // Suggestions appear only after the university AND the programme are chosen, so
            // the list is about this student's programme rather than a wall of every course.
            // Typed subjects still show (they are their own answer) whether or not the
            // suggestions are up.
            let typedOnly = viewModel.selectedCourses.filter { viewModel.catalogue.course(for: $0.id) == nil }
            let showsSuggestions = !viewModel.suggestedCourses.isEmpty
            if showsSuggestions || !typedOnly.isEmpty {
                SFChipFlow {
                    ForEach(viewModel.suggestedCourses) { course in
                        SFChoiceChip(
                            title: viewModel.courseTitle(course),
                            isSelected: viewModel.isSelected(course),
                            showsCheckmark: true
                        ) {
                            viewModel.toggle(course)
                        }
                    }
                    // Subjects the student typed: shown chosen, and a tap removes one.
                    ForEach(typedOnly) { course in
                        SFChoiceChip(title: course.name, isSelected: true, showsCheckmark: true) {
                            viewModel.toggle(course)
                        }
                    }
                }
                .animation(
                    Motion.respecting(Motion.quick, reduceMotion: reduceMotion),
                    value: viewModel.selectedCourses
                )
            } else if viewModel.catalogue.courses.isEmpty {
                // No catalogue to suggest at all: the add field below is the way in.
                Text(L10n.profileAcademicCoursesEmpty.string)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            SFTextField(
                label: L10n.profileAcademicAddCourse.string,
                text: $draftCourse,
                placeholder: L10n.profileAcademicAddCoursePlaceholder.string,
                submitLabel: .done,
                autocorrectionDisabled: false,
                onSubmit: { addDraftCourse() }
            )

            SFFieldFeedback(error: viewModel.liveCoursesError, hint: nil)
        }
    }

    /// Adds the typed subject on Return and clears the field, ready for the next one.
    private func addDraftCourse() {
        viewModel.addCustomCourse(draftCourse)
        draftCourse = ""
    }

    /// The caption above a control, hidden from VoiceOver because the control carries the
    /// same string as its own accessibility label — otherwise the caption is read out and
    /// then the control reads itself.
    private func fieldLabel(_ text: String) -> some View {
        Text(text)
            .font(.sfSubhead)
            .foregroundStyle(ColorTokens.textSecondary)
            .accessibilityHidden(true)
    }
}

// MARK: - Previews

#Preview("B01 Profile setup — academic") {
    ProfileSetupAcademicView(
        profile: MockProfileService(latency: .zero),
        catalogue: SeededCourseCatalogueStore.starter
    ) { _ in }
}

#Preview("B01 Profile setup — save rejected") {
    // The state that matters most on this screen and the hardest to reach by hand: the
    // server refusing the write, which is what a field outside the allowlist produces.
    let profile = MockProfileService(latency: .zero)
    profile.forceFailure(.writeRejected(reference: "profile-write-denied"))

    return ProfileSetupAcademicView(
        profile: profile,
        catalogue: SeededCourseCatalogueStore.starter
    ) { _ in }
}

#Preview("B01 Profile setup — empty catalogue") {
    // Proves the screen degrades to an explanation instead of an empty row, which is the state a
    // catalogue store that has not answered leaves the step in (`AcademicCatalogue.empty`).
    ProfileSetupAcademicView(
        profile: MockProfileService(latency: .zero),
        catalogue: .empty
    ) { _ in }
}
