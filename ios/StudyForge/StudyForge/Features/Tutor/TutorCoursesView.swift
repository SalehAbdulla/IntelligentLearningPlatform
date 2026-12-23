//
//  TutorCoursesView.swift
//  StudyForge
//
//  The tutor's **Courses** tab (D35): the full list, searchable, with an Active / Archived
//  segment, the archive swipe and an empty state per filter.
//
//  WHY THIS IS A TAB NOW
//  ---------------------
//  On the card dashboard this list lived inside Studio, under a hero, a carousel and the study
//  tools — the third thing on a scrolling screen. It is a job of its own ("what courses do I
//  have, which are archived, what is in this one"), so it gets a root. The data is the SAME
//  `TutorDashboardViewModel` the Studio tab uses (shared from the shell), so archiving here
//  moves the course in Studio too, and nothing is reloaded twice.
//

import SwiftUI

struct TutorCoursesView: View {

    let container: AppContainer
    /// Shared with the Studio tab (the shell owns it), so an archive here is reflected there.
    let viewModel: TutorDashboardViewModel
    /// Switches to the Create flow (the centre button's editor sheet) from the empty state.
    var onCreate: () -> Void = {}

    private enum Filter: String, CaseIterable, Identifiable {
        case active, archived
        var id: String { rawValue }
        var title: String {
            switch self {
            case .active: L10n.tutorCoursesActive.string
            case .archived: L10n.tutorCoursesArchived.string
            }
        }
    }

    @State private var filter: Filter = .active
    @State private var searchText = ""

    /// Reduce Motion: the segment switch is a cross-fade instead of a spring (`Motion.respecting`).
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The courses the current segment asks for, narrowed by the search field on name or code.
    private var shown: [Course] {
        let base = filter == .active ? viewModel.activeCourses : viewModel.archivedCourses
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return base }
        return base.filter {
            $0.name.localizedStandardContains(query) || $0.code.localizedStandardContains(query)
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {
                if let error = viewModel.error {
                    SFErrorBanner(error: error, onRecover: { Task { await viewModel.load() } })
                }

                segmentedFilter

                content
            }
            .padding(.horizontal, Layout.screenMargin)
            .padding(.top, Layout.rootTopInset)
            .padding(.bottom, Spacing.s6)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(ColorTokens.surface)
        // The tab bar already names this screen ("Courses") — no large title. There is no "+"
        // toolbar action any more (the centre Create button opens the editor, D35, and the empty
        // state keeps its in-content "Create course" button); the bar keeps the name for
        // VoiceOver and the first content element (the Active/Archived control) starts
        // `Layout.rootTopInset` below the fade with no empty band above it.
        .sfRootScreenTitle(L10n.tabCourses.string)
        .searchable(text: $searchText, prompt: L10n.tutorCoursesSearchPrompt.string)
        .sfTopScrollEdge()
        .task { await viewModel.load() }
    }

    // MARK: Filter segment

    /// Active / Archived, styled like the Review filter chips instead of the system's neutral
    /// grey segmented control: the selected segment carries `primaryContainer` with
    /// `onPrimaryContainer` text (the same blue tint the Review chips use), the unselected one
    /// `surfaceVariant` with secondary text. Two equal-width capsule buttons in an HStack, each
    /// 44 pt tall. `accessibilityLabel` keeps the "Filter courses" name.
    private var segmentedFilter: some View {
        HStack(spacing: Spacing.s2) {
            ForEach(Filter.allCases) { option in
                let selected = filter == option
                Button {
                    withAnimation(Motion.respecting(Motion.snappy, reduceMotion: reduceMotion)) {
                        filter = option
                    }
                } label: {
                    Text(option.title)
                        .font(.sfFootnote.weight(.semibold))
                        .foregroundStyle(selected ? ColorTokens.onPrimaryContainer : ColorTokens.textSecondary)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: Layout.minTouchTarget)
                        .background(selected ? ColorTokens.primaryContainer : ColorTokens.surfaceVariant, in: .capsule)
                        .sfHairline(radius: Radius.full)
                        .animation(Motion.respecting(Motion.snappy, reduceMotion: reduceMotion), value: selected)
                }
                .buttonStyle(.sfPress)
                .accessibilityLabel(option.title)
                .accessibilityAddTraits(selected ? [.isButton, .isSelected] : [.isButton])
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(L10n.tutorCoursesFilterAccessibility.string)
    }

    // MARK: Content

    @ViewBuilder
    private var content: some View {
        if viewModel.isLoading && viewModel.courses.isEmpty {
            loadingState
        } else if viewModel.courses.isEmpty {
            noCoursesState
        } else if filter == .archived && viewModel.archivedCourses.isEmpty {
            noArchivedState
        } else if shown.isEmpty {
            searchEmptyState
        } else {
            SFGroupedCard {
                ForEach(Array(shown.enumerated()), id: \.element.id) { index, course in
                    if index > 0 { SFGroupedDivider() }
                    NavigationLink {
                        CourseDetailView(container: container, courseId: course.id)
                    } label: {
                        row(course)
                    }
                    .buttonStyle(.sfPress)
                    .swipeActions(edge: .trailing) {
                        Button {
                            Task { await viewModel.setArchived(course, archived: !course.isArchived) }
                        } label: {
                            Label(
                                viewModel.archiveActionTitle(course),
                                systemImage: course.isArchived ? "tray.and.arrow.up" : "archivebox"
                            )
                        }
                        .tint(ColorTokens.primary)
                    }
                }
            }
        }
    }

    private var loadingState: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            ForEach(0..<3, id: \.self) { _ in
                RoundedRectangle(cornerRadius: Radius.l, style: .continuous)
                    .fill(ColorTokens.surfaceVariant)
                    .frame(height: 76)
                    .redacted(reason: .placeholder)
            }
        }
        .accessibilityHidden(true)
    }

    private var noCoursesState: some View {
        VStack(alignment: .leading, spacing: Spacing.s4) {
            SFEmptyState(systemImage: "rectangle.stack.badge.plus",
                         title: L10n.tutorHeroNoCoursesTitle.string,
                         message: viewModel.noCoursesBody)
            Button(action: onCreate) {
                SFPrimaryCTA(title: viewModel.createCourseTitle)
            }
            .buttonStyle(.sfPress)
            .accessibilityLabel(viewModel.createCourseTitle)
        }
    }

    private var noArchivedState: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(L10n.tutorNoArchivedTitle.string)
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textPrimary)
            Text(L10n.tutorNoArchivedBody.string)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private var searchEmptyState: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(L10n.tutorSearchNothingTitle.string(searchText))
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textPrimary)
            Text(L10n.tutorSearchNothingBody.string)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    /// One course row: the 28 pt colour square, name, code, term, students · materials, status
    /// chip and a chevron. No mastery: the data model has no per-course mastery (it is a
    /// cohort-level number on the detail screen), so nothing is shown rather than invented.
    private func row(_ course: Course) -> some View {
        HStack(alignment: .top, spacing: Spacing.s3) {
            RoundedRectangle(cornerRadius: Radius.s, style: .continuous)
                .fill(course.coverColour)
                .frame(width: 36, height: 36)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(course.name)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .lineLimit(1)

                // "IT8108 · Ends 18 Apr 2027" — one line, not truncated at default type sizes.
                Text("\(course.code) · \(L10n.tutorCourseEnds.string(endsDate(course)))")
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                    .fixedSize(horizontal: false, vertical: true)

                // The metadata line — "48 students · 2 published" — is INFO ONLY: no joining
                // mode mixed into it any more. Wraps rather than truncating: no lineLimit, no
                // scale-down, so at AX3 it takes the lines it needs and the row grows.
                Text("\(viewModel.enrolmentLabel(course)) · \(viewModel.materialLabel(course))")
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
                    .multilineTextAlignment(.leading)

                // The course's joining mode, as its OWN element when it isn't the default
                // (Open): a COMPACT caption badge (24-26 pt tall, NOT a 44 pt tap target — it is
                // not interactive; the row is the single tap target). textSecondary on
                // surfaceVariant with a hairline for readable contrast, icon + text, and ONE
                // combined VoiceOver label: "Joining: Join code".
                if course.enrolmentMode != .open {
                    HStack(spacing: Spacing.s1) {
                        Image(systemName: course.enrolmentMode.symbolName)
                            .font(.sfCaption)
                            .foregroundStyle(ColorTokens.textSecondary)
                            .accessibilityHidden(true)
                        Text(viewModel.enrolmentModeName(course.enrolmentMode))
                            .font(.sfCaption)
                            .foregroundStyle(ColorTokens.textSecondary)
                    }
                    .padding(.horizontal, Spacing.s2)
                    .frame(minHeight: 26)
                    .background(ColorTokens.surfaceVariant, in: .capsule)
                    .sfHairline(radius: Radius.full)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(
                        "\(L10n.tutorEnrolmentModeLabel.string): \(viewModel.enrolmentModeName(course.enrolmentMode))"
                    )
                }

                if course.isArchived {
                    Text(viewModel.archivedBadge)
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textTertiary)
                }
            }

            Spacer(minLength: Spacing.s2)

            Image(systemName: "chevron.right")
                .font(.sfCaption.weight(.semibold))
                .foregroundStyle(ColorTokens.textTertiary)
                .accessibilityHidden(true)
                .padding(.top, Spacing.s2)
        }
        // 14 pt vertical padding; the divider (56 pt inset) is `SFGroupedDivider` between rows.
        .padding(.horizontal, Spacing.s4)
        .padding(.vertical, 14)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    /// The course's term-end date, short ("18 Apr 2027").
    private func endsDate(_ course: Course) -> String {
        course.termEnd.formatted(.dateTime.day().month(.abbreviated).year())
    }
}

// MARK: - Previews

@MainActor
private func coursesPreviewModel(_ profile: DemoStaffProfile) -> TutorDashboardViewModel {
    TutorDashboardViewModel(uid: "uid_demo_tutor", store: AppContainer.demoOfflineStaff(profile).courses)
}

#Preview("Courses: busy") {
    NavigationStack {
        TutorCoursesView(container: .demoOfflineStaff(.tutorBusy), viewModel: coursesPreviewModel(.tutorBusy))
    }
}

#Preview("Courses: no courses") {
    NavigationStack {
        TutorCoursesView(container: .demoOfflineStaff(.tutorEmpty), viewModel: coursesPreviewModel(.tutorEmpty))
    }
}

#Preview("Courses: edge (long + Arabic titles, one archived)") {
    NavigationStack {
        TutorCoursesView(container: .demoOfflineStaff(.tutorEdge), viewModel: coursesPreviewModel(.tutorEdge))
    }
}

#Preview("Courses: AX3") {
    NavigationStack {
        TutorCoursesView(container: .demoOfflineStaff(.tutorEdge), viewModel: coursesPreviewModel(.tutorEdge))
    }
    .dynamicTypeSize(.accessibility3)
}

#Preview("Courses: iPhone SE") {
    NavigationStack {
        TutorCoursesView(container: .demoOfflineStaff(.tutorBusy), viewModel: coursesPreviewModel(.tutorBusy))
    }
    .previewDevice("iPhone SE (3rd generation)")
}
