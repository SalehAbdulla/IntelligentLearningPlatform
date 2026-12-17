//
//  CourseDetailView.swift
//  StudyForge
//
//  C02 — `25_Course_Detail`: one course and the materials filed under it.
//
//  WHY THE ROWS ARE NOT LINKS YET
//  ------------------------------
//  There is no material viewer until Phase 3 (C10), and a row that opens nothing is worse than a
//  row that states what it is. So each row is a statement — title, tags, type — and the screen's
//  job is to answer "what is in this course?". Phase 3 turns every row into a destination without
//  touching this layout.
//
//  The design's Course Detail also carries an Upload FAB and five tabs (Materials / Decks /
//  Quizzes / Plans / Members). Tabs need decks and quizzes stored per course; upload arrives in
//  Phase 2, when the import sheet learns to accept a course id. Recorded rather than faked.
//

import SwiftUI

struct StudentCourseDetailView: View {

    let container: AppContainer
    let course: CourseSummary

    @State private var materials: [Material] = []
    @State private var isLoading = true

    /// C03/C04's import sheet, filed into THIS course.
    @State private var isImporting = false

    /// C06's "Generate now" hands back the just-imported material for C11's action sheet.
    @State private var generateMaterial: Material?

    private var countText: String {
        materials.count == 1
            ? L10n.libraryCoursesMaterialOne.string
            : L10n.libraryCoursesMaterialMany.string(materials.count)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {
                header

                if isLoading {
                    ProgressView()
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else if materials.isEmpty {
                    emptyNote
                } else {
                    materialList
                }
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(ColorTokens.surface)
        .navigationTitle(course.title)
        .navigationBarTitleDisplayMode(.inline)
        // C02's Upload FAB: the sheet opens already filed into this course, so the student never
        // has to remember which course they were looking at.
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    isImporting = true
                } label: {
                    Label(L10n.importTitle.string, systemImage: "plus")
                }
                .accessibilityLabel(L10n.importTitle.string)
            }
        }
        .sheet(isPresented: $isImporting) {
            ImportMaterialView(
                store: container.materials,
                media: container.media,
                covers: container.materialCovers,
                courseId: course.id,
                courseTitle: course.title,
                onImported: { Task { await load() } },
                // C06's "Generate now" opens C11's action sheet for the material just imported.
                onGenerate: { material in generateMaterial = material }
            )
        }
        .sheet(item: $generateMaterial) { material in
            MaterialActionsSheet(container: container, material: material)
        }
        .task { await load() }
    }

    /// Reads the materials filed under this course.
    ///
    /// Refreshed after an import rather than mutated locally, so the count in the header and the
    /// list cannot disagree with what the store actually holds.
    private func load() async {
        materials = (try? await container.materials.all())?
            .filter { $0.courseId == course.id }
            .sorted { $0.createdAt > $1.createdAt } ?? []
        isLoading = false
    }

    // MARK: Header

    private var header: some View {
        HStack(alignment: .top, spacing: Spacing.s4) {
            Text(String(course.title.prefix(2)).uppercased())
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.onAccent)
                .frame(width: Spacing.s12, height: Spacing.s12)
                .background(
                    ColorTokens.Subject.color(for: course.id),
                    in: .rect(cornerRadius: Radius.m, style: .continuous)
                )
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: Spacing.s1) {
                Text(course.title)
                    .font(.sfTitleM)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                if let subtitle = course.subtitle {
                    Text(subtitle)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textSecondary)
                }

                Text(countText)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
            }
            .accessibilityElement(children: .combine)
        }
    }

    // MARK: Materials

    private var materialList: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Text(L10n.libraryCoursesDetailHeading.string)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)
                .textCase(.uppercase)
                .accessibilityAddTraits(.isHeader)

            VStack(spacing: 0) {
                ForEach(materials) { material in
                    NavigationLink {
                        MaterialDetailView(container: container, material: material)
                    } label: {
                    HStack(spacing: Spacing.s3) {
                        Image(systemName: material.source.symbolName)
                            .font(.sfFootnote)
                            .foregroundStyle(ColorTokens.primary)
                            .frame(width: Spacing.s8, height: Spacing.s8)
                            .background(ColorTokens.primaryContainer, in: .rect(cornerRadius: Radius.s))
                            .accessibilityHidden(true)

                        VStack(alignment: .leading, spacing: Spacing.s1) {
                            Text(material.title)
                                .font(.sfBodyEmph)
                                .foregroundStyle(ColorTokens.textPrimary)
                                .lineLimit(2)

                            if !material.tags.isEmpty {
                                Text(material.tags.map { "#\($0)" }.joined(separator: "  "))
                                    .font(.sfCaption)
                                    .foregroundStyle(ColorTokens.textTertiary)
                                    .lineLimit(1)
                            }
                        }

                        Spacer(minLength: Spacing.s2)

                        Text(material.source.title)
                            .font(.sfCaption)
                            .foregroundStyle(ColorTokens.textTertiary)
                    }
                    .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
                    .accessibilityElement(children: .combine)
                    }
                    .buttonStyle(.sfPressSilent)
                }
            }
            .padding(.horizontal, Spacing.s4)
            .sfElevation(.card)
        }
    }

    private var emptyNote: some View {
        Text(L10n.libraryCoursesDetailEmpty.string)
            .font(.sfCallout)
            .foregroundStyle(ColorTokens.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Spacing.s4)
            .sfElevation(.card)
    }
}

// MARK: - Previews

#Preview("C02 Student course detail") {
    NavigationStack {
        StudentCourseDetailView(
            container: .previewing(materials: InMemoryMaterialStore(seededWith: Material.samples)),
            course: CourseSummary(
                id: "cs201",
                title: "Data Structures",
                materialCount: 1,
                lastUpdated: .now
            )
        )
    }
}
