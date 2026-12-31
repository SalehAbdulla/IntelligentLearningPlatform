//
//  CourseDetailView.swift
//  StudyForge
//
//  J04 + J05 + J10, `102_Tutor_Course_Roster_{M2}`, `103_Tutor_Material_Publish_{M2}` and
//  `108_Tutor_Gradebook_Export_{M2}` (docs/03 §J).
//
//  WHY THE GRADEBOOK IS A SHARE LINK AND NOT AN "EXPORT" BUTTON
//  ------------------------------------------------------------
//  J10 says "Export CSV / PDF". The honest iOS way to hand a file to another app is the system
//  share sheet, it reaches Files, Mail, Numbers and AirDrop without the app writing to a
//  location it does not own. So the CSV is written to a temporary file and offered through
//  `ShareLink`, and the row says what has to happen first when there is nothing to export.
//

import SwiftUI

// Accessibility: each row combines its content, the decorative glyphs are hidden, and the cover-colour
// picker announces the swatch it has chosen.

struct CourseDetailView: View {

    let container: AppContainer

    @State private var viewModel: CourseDetailViewModel
    @State private var showingPublish = false
    @State private var showingInvite = false
    @State private var showingAddStudent = false
    @State private var gradebookURL: URL?

    init(container: AppContainer, courseId: String) {
        self.container = container
        _viewModel = State(initialValue: CourseDetailViewModel(
            uid: container.session?.id ?? "",
            courseId: courseId,
            store: container.courses,
            materials: container.materials,
            directory: container.studentDirectory
        ))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {
                if let error = viewModel.error {
                    SFErrorBanner(error: error, onRecover: { Task { await viewModel.load() } })
                }

                header
                tutorActions
                publishedSection
                rosterSection
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(ColorTokens.surface)
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.inline)
        .searchable(
            text: $viewModel.searchText,
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: viewModel.searchPlaceholder
        )
        .task {
            await viewModel.load()
            writeGradebook()
        }
        .sheet(isPresented: $showingPublish) { publishSheet }
        .sheet(isPresented: $showingInvite) { inviteSheet }
        .sheet(isPresented: $showingAddStudent) { addStudentSheet }
    }

    // MARK: Header

    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            HStack(spacing: Spacing.s3) {
                RoundedRectangle(cornerRadius: Radius.s)
                    .fill(viewModel.course?.coverColour ?? ColorTokens.primary)
                    .frame(width: 6)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: Spacing.s1) {
                    Text(viewModel.title)
                        .font(.sfTitleM)
                        .foregroundStyle(ColorTokens.textPrimary)

                    Text(viewModel.course?.code ?? "")
                        .font(.sfMono)
                        .foregroundStyle(ColorTokens.textSecondary)
                }
            }

            Text("\(viewModel.cohort.students) · \(viewModel.cohort.averageMastery)%")
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textTertiary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Tutor actions, the way into J06, J07, J09 and J03

    private var tutorActions: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            NavigationLink {
                ReviewQueueView(container: container, courseId: viewModel.courseId)
            } label: {
                actionRow(viewModel.reviewTitle, symbol: "checkmark.seal")
            }

            NavigationLink {
                AnnouncementComposeView(container: container, courseId: viewModel.courseId)
            } label: {
                actionRow(viewModel.announceTitle, symbol: "megaphone")
            }

            if let course = viewModel.course {
                NavigationLink {
                    CourseEditorView(container: container, course: course)
                } label: {
                    actionRow(L10n.tutorEditCourse.string, symbol: "pencil")
                }
            }

            if viewModel.isTutor {
                NavigationLink {
                    ContentStudioView(container: container, courseId: viewModel.courseId)
                } label: {
                    actionRow(L10n.tutorContentStudioTitle.string, symbol: "wand.and.stars")
                }
            }

            shareGradebook
            archiveRow
        }
    }

    /// J02's archive action, on the screen a tutor is already looking at.
    ///
    /// WHY BOTH A SWIPE AND A ROW
    /// --------------------------
    /// The swipe on the dashboard's course card is the gesture docs/03 §J asks for, but a swipe
    /// is invisible to VoiceOver and undiscoverable to anyone who has not been told it exists.
    /// This is the same action, named in words, and it is the only caller of
    /// `CourseDetailViewModel.setArchived`, which was written for J02 and, until this row
    /// existed, was dead code.
    @ViewBuilder
    private var archiveRow: some View {
        if viewModel.course != nil {
            Button {
                Task { await viewModel.setArchived(!viewModel.isArchived) }
            } label: {
                actionRow(
                    viewModel.isArchived ? viewModel.unarchiveTitle : viewModel.archiveTitle,
                    symbol: viewModel.isArchived ? "tray.and.arrow.up" : "archivebox"
                )
            }
            .buttonStyle(.plain)
        }
    }

    private func actionRow(_ label: String, symbol: String) -> some View {
        Label(label, systemImage: symbol)
            .font(.sfBodyEmph)
            .foregroundStyle(ColorTokens.primary)
            .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
    }

    @ViewBuilder
    private var shareGradebook: some View {
        if let url = gradebookURL {
            ShareLink(item: url) {
                Label(viewModel.exportTitle, systemImage: "square.and.arrow.up")
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.primary)
                    .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
            }
        } else {
            Text(viewModel.exportEmpty)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textTertiary)
                .frame(minHeight: Layout.minTouchTarget, alignment: .leading)
        }
    }

    // MARK: Published material (J05)

    private var publishedSection: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            HStack {
                Text(viewModel.publishedHeading)
                    .font(.sfSubhead)
                    .foregroundStyle(ColorTokens.textSecondary)

                Spacer(minLength: Spacing.s2)

                Button(viewModel.publishActionTitle) { showingPublish = true }
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.primary)
            }

            if viewModel.publishedMaterials.isEmpty {
                Text(viewModel.publishedNone)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                ForEach(viewModel.publishedMaterials) { material in
                    HStack(spacing: Spacing.s2) {
                        Text(material.title)
                            .font(.sfBody)
                            .foregroundStyle(ColorTokens.textPrimary)
                            .lineLimit(2)

                        Spacer(minLength: Spacing.s2)

                        Text(viewModel.publishedStatusLabel(material))
                            .font(.sfCaption)
                            .foregroundStyle(
                                material.isLive() ? ColorTokens.successText : ColorTokens.warningText
                            )
                    }
                    .frame(minHeight: Layout.minTouchTarget)
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
    }

    // MARK: Roster (J04)

    private var rosterSection: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            HStack {
                Text(viewModel.rosterTitle)
                    .font(.sfSubhead)
                    .foregroundStyle(ColorTokens.textSecondary)

                Spacer(minLength: Spacing.s2)

                Button(viewModel.addStudentTitle) { showingAddStudent = true }
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.primary)
            }

            if !viewModel.hasRoster {
                VStack(alignment: .leading, spacing: Spacing.s1) {
                    Text(viewModel.rosterEmptyTitle)
                        .font(.sfBodyEmph)
                        .foregroundStyle(ColorTokens.textPrimary)

                    Text(viewModel.rosterEmptyBody)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } else if viewModel.searchFoundNothing {
                Text(viewModel.rosterNoMatch)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textTertiary)
            } else {
                ForEach(viewModel.roster) { enrollment in
                    rosterRow(enrollment)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
    }

    private func rosterRow(_ enrollment: Enrollment) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s1) {
            HStack(spacing: Spacing.s2) {
                Text(enrollment.studentName)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)

                if enrollment.status == .pending {
                    SFBadge(
                        title: L10n.tutorPendingBadge.string,
                        systemImage: "clock.fill",
                        tint: ColorTokens.secondaryText
                    )
                }

                if enrollment.isAtRisk {
                    SFBadge(
                        title: L10n.tutorAtRiskBadge.string,
                        systemImage: "exclamationmark.triangle.fill",
                        tint: ColorTokens.warningText
                    )
                }

                Spacer(minLength: 0)
            }

            Text("\(viewModel.studentIdLabel) \(enrollment.studentNumber) · \(viewModel.masteryLabel(enrollment))")
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textSecondary)

            Text(viewModel.lastActiveLabel(enrollment))
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textTertiary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, Spacing.s2)
        .accessibilityElement(children: .combine)
    }

    // MARK: Publish sheet (J05)

    private var publishSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s5) {
                    if viewModel.availableMaterials.isEmpty {
                        Text(viewModel.publishEmpty)
                            .font(.sfCallout)
                            .foregroundStyle(ColorTokens.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    } else {
                        VStack(spacing: Spacing.s2) {
                            ForEach(viewModel.availableMaterials) { material in
                                materialRow(material)
                            }
                        }

                        DatePicker(
                            viewModel.publishDateLabel,
                            selection: $viewModel.publishDate,
                            displayedComponents: [.date, .hourAndMinute]
                        )
                        .font(.sfCallout)
                        .tint(ColorTokens.primary)

                        Toggle(viewModel.notifyStudentsTitle, isOn: $viewModel.notifyStudents)
                            .font(.sfCallout)
                            .tint(ColorTokens.primary)

                        SFPrimaryButton(
                            title: viewModel.publishActionTitle,
                            isEnabled: viewModel.canPublish,
                            action: {
                                Task {
                                    if await viewModel.publish() {
                                        showingPublish = false
                                        writeGradebook()
                                    }
                                }
                            }
                        )
                    }
                }
                .padding(Layout.screenMargin)
                .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .background(ColorTokens.surface)
            .navigationTitle(viewModel.publishTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.commonClose.string) { showingPublish = false }
                }
            }
        }
    }

    private func materialRow(_ material: Material) -> some View {
        let isSelected = viewModel.publishSelection == material.id

        return Button {
            viewModel.publishSelection = material.id
        } label: {
            HStack(spacing: Spacing.s3) {
                Image(systemName: material.source.symbolName)
                    .foregroundStyle(isSelected ? ColorTokens.primary : ColorTokens.textTertiary)
                    .accessibilityHidden(true)

                Text(material.title)
                    .font(.sfBody)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)

                Spacer(minLength: 0)

                Image(systemName: isSelected ? "largecircle.fill.circle" : "circle")
                    .foregroundStyle(isSelected ? ColorTokens.primary : ColorTokens.textTertiary)
                    .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Spacing.s4)
            .frame(minHeight: Layout.minTouchTarget)
            .background(
                isSelected ? ColorTokens.primaryContainer : ColorTokens.surfaceVariant,
                in: .rect(cornerRadius: Radius.l)
            )
            .overlay {
                RoundedRectangle(cornerRadius: Radius.l)
                    .strokeBorder(
                        isSelected ? ColorTokens.primary : ColorTokens.outline,
                        lineWidth: isSelected ? 1.5 : 1
                    )
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }

    // MARK: Invite sheet (J04)

    private var inviteSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s5) {
                    SFTextField(
                        label: viewModel.inviteNameLabel,
                        text: $viewModel.inviteName,
                        placeholder: viewModel.inviteNamePlaceholder,
                        autocapitalization: .words
                    )

                    SFTextField(
                        label: viewModel.inviteNumberLabel,
                        text: $viewModel.inviteNumber,
                        placeholder: "",
                        keyboard: .numberPad
                    )

                    SFPrimaryButton(
                        title: viewModel.inviteTitle,
                        isLoading: viewModel.isInviting,
                        isEnabled: viewModel.canInvite,
                        action: {
                            Task {
                                if await viewModel.invite() {
                                    showingInvite = false
                                    writeGradebook()
                                }
                            }
                        }
                    )
                }
                .padding(Layout.screenMargin)
                .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .background(ColorTokens.surface)
            .navigationTitle(viewModel.inviteTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.commonCancel.string) { showingInvite = false }
                }
            }
        }
    }

    // MARK: Add-student picker (J04)

    /// The picker that adds a REAL student account to the roster.
    ///
    /// WHY THIS REPLACED THE TYPED-NAME INVITE AS THE PRIMARY ACTION
    /// -------------------------------------------------------------
    /// A typed name and number minted `invited_<uuid>` — a uid no account could ever sign in as —
    /// so the row was a placeholder rather than a member: the student never saw the course and the
    /// roster never saw the student. The picker adds the account by its real uid, which is what
    /// `enrolledUids` and `enrollments/{uid_courseId}` (and the security rules) are keyed on. The
    /// typed-name path stays as a fallback for an account that has no profile yet — the directory
    /// only lists accounts that have signed in and written a `users/{uid}` document.
    private var addStudentSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s5) {
                    SFTextField(
                        label: viewModel.addStudentSearchPlaceholder,
                        text: $viewModel.studentQuery,
                        placeholder: viewModel.addStudentSearchPlaceholder,
                        submitLabel: .search,
                        autocorrectionDisabled: true,
                        onSubmit: { Task { await viewModel.searchStudents() } }
                    )

                    if viewModel.isSearchingStudents || !viewModel.hasSearchedStudents {
                        ProgressView()
                            .frame(maxWidth: .infinity, alignment: .leading)
                    } else if let error = viewModel.studentDirectoryError {
                        SFErrorBanner(error: error) {
                            Task { await viewModel.searchStudents() }
                        }
                    } else if viewModel.addableStudents.isEmpty {
                        Text(viewModel.addableStudentsIsUnfilteredEmpty
                             ? viewModel.addStudentEmpty
                             : viewModel.addStudentNoMatch)
                            .font(.sfCallout)
                            .foregroundStyle(ColorTokens.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    } else {
                        VStack(alignment: .leading, spacing: Spacing.s2) {
                            ForEach(viewModel.addableStudents) { candidate in
                                addStudentRow(candidate)
                            }
                        }
                    }

                    Button(viewModel.addStudentInviteFallback) {
                        showingAddStudent = false
                        showingInvite = true
                    }
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.primary)
                }
                .padding(Layout.screenMargin)
                .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .background(ColorTokens.surface)
            .navigationTitle(viewModel.addStudentTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.commonCancel.string) { showingAddStudent = false }
                }
            }
        }
        .task { await viewModel.searchStudents() }
    }

    private func addStudentRow(_ candidate: StudentCandidate) -> some View {
        HStack(spacing: Spacing.s3) {
            Text(SFMonogram.initials(from: candidate.displayName))
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.onPrimaryContainer)
                .frame(width: 36, height: 36)
                .background(ColorTokens.primaryContainer, in: .circle)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: Spacing.s1) {
                Text(candidate.displayName)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .lineLimit(2)

                if !candidate.email.isEmpty {
                    Text(candidate.email)
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: Spacing.s2)

            Button(viewModel.addStudentAction) {
                Task {
                    if await viewModel.addStudent(candidate) {
                        writeGradebook()
                    }
                }
            }
            .font(.sfFootnote.weight(.semibold))
            .foregroundStyle(ColorTokens.primary)
            .buttonStyle(.plain)
            .disabled(viewModel.isAddingStudent)
            .accessibilityLabel(
                "\(viewModel.addStudentAction) \(candidate.displayName)"
            )
        }
        .padding(Spacing.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
        .accessibilityElement(children: .combine)
    }

    // MARK: Gradebook file (J10)

    /// Writes the CSV after every roster change, so the share link always offers the current
    /// file rather than a stale one left by an earlier export.
    private func writeGradebook() {
        guard viewModel.canExport else {
            gradebookURL = nil
            return
        }

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("gradebook-\(viewModel.courseId).csv")

        do {
            try viewModel.gradebookCSV().write(to: url, atomically: true, encoding: .utf8)
            gradebookURL = url
        } catch {
            gradebookURL = nil
        }
    }
}

// MARK: - Previews

#Preview("J04 Course detail") {
    NavigationStack {
        CourseDetailView(container: .previewing(), courseId: Course.sample.id)
    }
}
