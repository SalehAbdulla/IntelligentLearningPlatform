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

                Picker("", selection: $filter) {
                    ForEach(Filter.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
                .pickerStyle(.segmented)
                .accessibilityLabel(L10n.tutorCoursesFilterAccessibility.string)

                content
            }
            .padding(.horizontal, Layout.screenMargin)
            .padding(.top, Spacing.s3)
            .padding(.bottom, Spacing.s6)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(ColorTokens.surface)
        .navigationTitle(L10n.tabCourses.string)
        .navigationBarTitleDisplayMode(.large)
        .searchable(text: $searchText, prompt: L10n.tutorCoursesSearchPrompt.string)
        .toolbar {
            // Same create sheet as the centre button — a second, more findable affordance in
            // the Courses header, next to the title.
            ToolbarItem(placement: .topBarTrailing) {
                Button(action: onCreate) {
                    Image(systemName: "plus")
                }
                .accessibilityLabel(L10n.tutorCoursesAdd.string)
            }
        }
        .sfTopScrollEdge()
        .task { await viewModel.load() }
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

                // "48 students · 2 published" plus the joining mode ONLY when it isn't the
                // default (Open), as a small icon + word.
                HStack(spacing: Spacing.s1) {
                    Text("\(viewModel.enrolmentLabel(course)) · \(viewModel.materialLabel(course))")
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textTertiary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                    if course.enrolmentMode != .open {
                        Image(systemName: course.enrolmentMode.symbolName)
                            .font(.sfCaption)
                            .foregroundStyle(ColorTokens.textTertiary)
                            .accessibilityHidden(true)
                        Text(viewModel.enrolmentModeName(course.enrolmentMode))
                            .font(.sfFootnote)
                            .foregroundStyle(ColorTokens.textTertiary)
                            .lineLimit(1)
                    }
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
