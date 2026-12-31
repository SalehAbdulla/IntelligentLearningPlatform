//
//  CoursesListView.swift
//  StudyForge
//
//  C01 — `24_Courses_List`: the student's courses, as a section of the library.
//
//  WHY IT IS REACHED FROM THE LIBRARY AND NOT A SIXTH TAB
//  -----------------------------------------------------
//  The design's spine is five tabs and docs/03 §5 measured them off the file; a sixth would mean
//  redrawing the bar on seven screens. Courses are a way of READING the library — the same
//  materials, grouped by the course they belong to — so they live one tap inside it, beside
//  folders, collections and groups.
//
//  WHAT IT SHOWS, AND WHERE EACH PART COMES FROM
//  ---------------------------------------------
//  One card per course the student said they are taking (`academicProfile.courseIds`), named by
//  the catalogue, with the number of materials filed under it. Anything filed with no course sits
//  in an "Unfiled" list underneath, because a material must never be invisible just because it was
//  never categorised.
//

import SwiftUI

struct CoursesListView: View {

    let container: AppContainer

    @State private var viewModel: CourseLibraryViewModel

    init(container: AppContainer) {
        self.container = container
        _viewModel = State(
            initialValue: CourseLibraryViewModel(
                materials: container.materials,
                catalogue: container.catalogue,
                courseIds: container.storedProfile?.academicProfile?.courseIds ?? []
            )
        )
    }

    var body: some View {
        Group {
            if viewModel.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let error = viewModel.error {
                SFErrorBanner(error: error, onRecover: { Task { await viewModel.load() } })
                    .padding(Layout.screenMargin)
            } else if viewModel.isEmpty {
                emptyState
            } else {
                content
            }
        }
        .background(ColorTokens.surface)
        // A PUSHED screen keeps its title — the tab bar is not visible here, so this is the only
        // thing naming the place. The "no repeated page name" rule applies to tab roots, not to
        // screens stacked on top of them.
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.load() }
    }

    // MARK: Content

    private var content: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {
                LazyVGrid(
                    columns: [
                        GridItem(.flexible(), spacing: Spacing.s3),
                        GridItem(.flexible(), spacing: Spacing.s3),
                    ],
                    spacing: Spacing.s3
                ) {
                    ForEach(viewModel.courses) { course in
                        NavigationLink {
                            StudentCourseDetailView(container: container, course: course)
                        } label: {
                            courseCard(course)
                        }
                        .buttonStyle(.sfPress)
                    }
                }

                if !viewModel.unfiled.isEmpty {
                    unfiledSection
                }
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }

    /// One course. The tile colour comes from the shared subject palette, keyed on the course id,
    /// so the same course is the same colour everywhere it is drawn.
    private func courseCard(_ course: CourseSummary) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Text(String(course.title.prefix(2)).uppercased())
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.onAccent)
                .frame(width: Spacing.s10, height: Spacing.s10)
                .background(
                    ColorTokens.Subject.color(for: course.id),
                    in: .rect(cornerRadius: Radius.m, style: .continuous)
                )
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: Spacing.s1) {
                Text(course.title)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)

                if let subtitle = course.subtitle {
                    Text(subtitle)
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textTertiary)
                        .lineLimit(1)
                }

                Text(viewModel.materialCount(course.materialCount))
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, minHeight: Spacing.s12 * 2, alignment: .topLeading)
        .padding(Spacing.s4)
        .sfElevation(.card)
        .accessibilityElement(children: .combine)
    }

    private var unfiledSection: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Text(viewModel.unfiledHeading)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)
                .textCase(.uppercase)
                .accessibilityAddTraits(.isHeader)

            VStack(spacing: 0) {
                ForEach(viewModel.unfiled) { material in
                    HStack(spacing: Spacing.s3) {
                        Image(systemName: material.source.symbolName)
                            .font(.sfFootnote)
                            .foregroundStyle(ColorTokens.primary)
                            .frame(width: Spacing.s8, height: Spacing.s8)
                            .background(ColorTokens.primaryContainer, in: .rect(cornerRadius: Radius.s))
                            .accessibilityHidden(true)

                        Text(material.title)
                            .font(.sfBody)
                            .foregroundStyle(ColorTokens.textPrimary)
                            .lineLimit(2)

                        Spacer(minLength: Spacing.s2)

                        Text(material.source.title)
                            .font(.sfCaption)
                            .foregroundStyle(ColorTokens.textTertiary)
                    }
                    .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(.horizontal, Spacing.s4)
            .sfElevation(.card)
        }
    }

    // MARK: Empty

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Image(systemName: "books.vertical")
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.primary)
                .accessibilityHidden(true)

            Text(viewModel.emptyTitle)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)

            Text(viewModel.emptyBody)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            NavigationLink {
                ProfileEditView(container: container)
            } label: {
                Text(viewModel.emptyAction)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.primary)
                    .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
            }
            .buttonStyle(.sfPress)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Layout.screenMargin)
        .accessibilityElement(children: .contain)
    }
}

// MARK: - Previews

#Preview("C01 Courses: with courses") {
    NavigationStack {
        CoursesListView(
            container: .previewing(materials: InMemoryMaterialStore(seededWith: Material.samples))
        )
    }
}

#Preview("C01 Courses: empty") {
    NavigationStack {
        CoursesListView(container: .previewing())
    }
}
